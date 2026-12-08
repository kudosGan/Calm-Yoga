import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../config.dart';
import '../logic/access_rules.dart';
import '../logic/booking_rules.dart';
import '../logic/calendar.dart';
import '../logic/class_rules.dart';
import '../logic/trial_rules.dart';
import '../models/student.dart';
import '../models/yoga_class.dart';
import 'yoga_repository.dart';

/// The real version: logins and one shared database on Firebase. The server
/// enforces the same rules again (see firestore.rules).
class FirebaseRepository implements YogaRepository {
  FirebaseRepository._(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final _user = ValueNotifier<AppUser?>(null);

  @override
  ValueListenable<AppUser?> get user => _user;

  @override
  bool get isPractice => false;

  static Future<FirebaseRepository> open(
    FirebaseAuth auth,
    FirebaseFirestore db,
  ) async {
    final repository = FirebaseRepository._(auth, db);
    try {
      // Waits for a login saved from last time.
      await auth.authStateChanges().first;
      await repository._loadUser();
    } on FirebaseException {
      // No connection: start logged out, pages will explain.
    }
    return repository;
  }

  // Accounts

  @override
  Future<void> enroll({
    required String name,
    required String email,
    String password = '',
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanName.isEmpty) throw const YogaException('Please enter your name.');
    if (cleanName.length > 100) {
      throw const YogaException('Please use a shorter name.');
    }
    if (password.length < 8) {
      throw const YogaException('Please use a password of 8 or more letters.');
    }
    await _guard(() async {
      final current = _auth.currentUser;
      final User account;
      if (current != null && current.isAnonymous) {
        // Keeps the same id, so a used free trial stays used.
        final linked = await current.linkWithCredential(
          EmailAuthProvider.credential(email: cleanEmail, password: password),
        );
        account = linked.user!;
      } else {
        final created = await _auth.createUserWithEmailAndPassword(
          email: cleanEmail,
          password: password,
        );
        account = created.user!;
      }
      await account.getIdToken(true);
      await _createStudent(account.uid, cleanName, cleanEmail);
      await _loadUser();
    });
  }

  @override
  Future<void> logIn(String email, [String password = '']) => _guard(() async {
    if (email.trim().isEmpty || password.isEmpty) {
      throw const YogaException('Please enter your email and password.');
    }
    await _auth.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    await _loadUser();
  });

  @override
  Future<void> resetPassword(String email) => _guard(() async {
    if (!email.contains('@')) {
      throw const YogaException('Please enter your email first.');
    }
    await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
  });

  @override
  Future<void> logOut() => _guard(() async {
    await _auth.signOut();
    _user.value = null;
  });

  Future<void> _loadUser() async {
    final account = _auth.currentUser;
    // An anonymous account is only a visitor trying a free class.
    if (account == null || account.isAnonymous) {
      _user.value = null;
      return;
    }
    final uid = account.uid;
    if ((await _db.doc('teachers/$uid').get()).exists) {
      _user.value = AppUser(id: uid, name: 'Teacher', isTeacher: true);
      return;
    }
    final doc = await _db.doc('students/$uid').get();
    var name = doc.data()?['name'] as String?;
    if (name == null) {
      // Enrolling was cut off after the login was made: finish it.
      name = account.email!.split('@').first;
      await _createStudent(uid, name, account.email!);
    }
    _user.value = AppUser(id: uid, name: name);
  }

  Future<void> _createStudent(String uid, String name, String email) =>
      _db.doc('students/$uid').set({
        'name': name,
        'email': email,
        'accessGranted': false,
        'blocked': false,
        'accessEnds': null,
        'accessUntil': null,
      });

  // Students

  @override
  Future<List<ClassListing>> upcomingClasses() => _guard(() async {
    final classes = await _upcoming();
    final booked = await _bookedIds();
    return [for (final c in classes) _listing(c, booked)];
  });

  @override
  Future<MyClasses> myClasses() => _guard(() async {
    final student = await _currentStudent();
    final now = DateTime.now();
    final booked = await _bookedIds();
    final mine = (await _upcoming()).where(
      (c) => booked.contains(c.yogaClass.id),
    );
    return MyClasses(
      status: accessStatus(student, now),
      accessEnds: student.accessEnds,
      classes: [
        for (final c in mine)
          _listing(
            c,
            booked,
            joinLink:
                canSeeJoinLink(
                  student: student,
                  yogaClass: c.yogaClass,
                  isBooked: true,
                  now: now,
                )
                ? await _link(c.yogaClass.id, 'join')
                : null,
          ),
      ],
    );
  });

  @override
  Future<String?> whyCannotBook(String classId) => _guard(() async {
    final student = await _currentStudent();
    final found = await _findClass(classId);
    return bookingProblem(
      student: student,
      yogaClass: found.yogaClass,
      bookedCount: found.bookedCount,
      alreadyBooked: (await _booking(student.id, classId).get()).exists,
      now: DateTime.now(),
    );
  });

  @override
  Future<String?> joinLinkFor(String classId) => _guard(() async {
    final student = await _currentStudent();
    final allowed = canSeeJoinLink(
      student: student,
      yogaClass: (await _findClass(classId)).yogaClass,
      isBooked: (await _booking(student.id, classId).get()).exists,
      now: DateTime.now(),
    );
    return allowed ? _link(classId, 'join') : null;
  });

  @override
  Future<void> book(String classId) => _guard(() async {
    final problem = await whyCannotBook(classId);
    if (problem != null) throw YogaException(problem);
    final booking = _booking(_auth.currentUser!.uid, classId);
    final classDoc = _db.doc('classes/$classId');
    // One step, so two people cannot take the last place.
    final full = await _db.runTransaction((transaction) async {
      final data = (await transaction.get(classDoc)).data()!;
      final count = data['bookedCount'] as int;
      if (count >= (data['capacity'] as int)) return true;
      transaction.set(booking, {'bookedAt': FieldValue.serverTimestamp()});
      transaction.update(classDoc, {'bookedCount': count + 1});
      return false;
    });
    if (full) throw const YogaException('This class is full.');
  });

  @override
  Future<void> cancelBooking(String classId) => _guard(() async {
    final booking = _booking((await _currentStudent()).id, classId);
    final classDoc = _db.doc('classes/$classId');
    await _db.runTransaction((transaction) async {
      if (!(await transaction.get(booking)).exists) return;
      final data = (await transaction.get(classDoc)).data()!;
      transaction.delete(booking);
      transaction.update(classDoc, {
        'bookedCount': (data['bookedCount'] as int) - 1,
      });
    });
  });

  // Free trial

  @override
  Future<TrialInfo> trialFor(String classId) => _guard(() async {
    final user = _user.value;
    if (user != null) {
      if (user.isTeacher) return const TrialInfo(TrialState.notOffered);
      final status = accessStatus(await _currentStudent(), DateTime.now());
      if (status != AccessStatus.waiting) {
        return const TrialInfo(TrialState.notOffered);
      }
    }
    final doc = (await _db.doc('classes/$classId').get()).data();
    if (doc == null) throw const YogaException('Class not found.');
    final yogaClass = _classFrom(classId, doc);
    final trial = await _myTrial();
    final state = trialState(
      yogaClass: yogaClass,
      hasTrialLink: doc['hasTrial'] == true,
      trial: trial,
      now: DateTime.now(),
    );
    if (state != TrialState.running) return TrialInfo(state);
    return TrialInfo(
      state,
      link: await _link(classId, 'trial'),
      ends: trialEnds(trial!, yogaClass),
    );
  });

  @override
  Future<void> startTrial(String classId) => _guard(() async {
    final info = await trialFor(classId);
    if (info.state == TrialState.running) return;
    if (info.state != TrialState.available) {
      throw const YogaException('The free trial is not available now.');
    }
    if (_auth.currentUser == null) await _auth.signInAnonymously();
    await _db.doc('trials/${_auth.currentUser!.uid}').set({
      'classId': classId,
      'startedAt': FieldValue.serverTimestamp(),
    });
  });

  Future<Trial?> _myTrial() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    final data = (await _db.doc('trials/$uid').get()).data();
    if (data == null) return null;
    return Trial(
      classId: data['classId'] as String,
      startedAt: (data['startedAt'] as Timestamp).toDate().toUtc(),
    );
  }

  // Teacher

  @override
  Future<List<ClassListing>> teacherClasses() => _guard(() async {
    _requireTeacher();
    final classes = await _upcoming();
    return Future.wait([
      for (final c in classes)
        () async {
          final id = c.yogaClass.id;
          return _listing(
            c,
            const {},
            joinLink: await _link(id, 'join'),
            trialLink: await _link(id, 'trial'),
          );
        }(),
    ]);
  });

  @override
  Future<void> saveClass({
    String? id,
    required String title,
    required DateTime start,
    required int capacity,
    required String description,
    required String joinLink,
    String trialLink = '',
  }) => _guard(() async {
    _requireTeacher();
    final old = id == null ? null : await _findClass(id);
    final problem = classProblem(
      title: title,
      start: start,
      oldStart: old?.yogaClass.start,
      capacity: capacity,
      booked: old?.bookedCount ?? 0,
      joinLink: joinLink,
      trialLink: trialLink,
      now: DateTime.now(),
    );
    if (problem != null) throw YogaException(problem);

    final classes = _db.collection('classes');
    final classDoc = id == null ? classes.doc() : classes.doc(id);
    final fields = {
      'title': title.trim(),
      'start': Timestamp.fromDate(start),
      'capacity': capacity,
      'description': description.trim(),
      'hasTrial': trialLink.trim().isNotEmpty,
    };
    final batch = _db.batch();
    if (id == null) {
      batch.set(classDoc, {...fields, 'cancelled': false, 'bookedCount': 0});
    } else {
      // Leaves the booking count alone, even if someone books right now.
      batch.update(classDoc, fields);
    }
    batch.set(classDoc.collection('private').doc('join'), {
      'link': joinLink.trim(),
    });
    batch.set(classDoc.collection('private').doc('trial'), {
      'link': trialLink.trim(),
    });
    await batch.commit();
  });

  @override
  Future<void> cancelClass(String classId) => _guard(() async {
    _requireTeacher();
    await _db.doc('classes/$classId').update({'cancelled': true});
  });

  @override
  Future<List<Student>> students() => _guard(() async {
    _requireTeacher();
    final found = await _db.collection('students').get();
    return [
      for (final doc in found.docs)
        // The teacher's own sign-up is not a student.
        if (doc.id != _user.value!.id) _studentFrom(doc.id, doc.data()),
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  });

  @override
  Future<void> setAccess(
    String studentId, {
    required bool accessGranted,
    required DateTime? accessEnds,
    required bool blocked,
  }) => _guard(() async {
    _requireTeacher();
    final ends = accessEnds;
    await _db.doc('students/$studentId').update({
      'accessGranted': accessGranted,
      'blocked': blocked,
      'accessEnds': ends?.toIso8601String().substring(0, 10),
      // The server's cut-off: the end of that day where the teacher is.
      'accessUntil': ends == null
          ? null
          : Timestamp.fromDate(DateTime(ends.year, ends.month, ends.day + 1)),
    });
  });

  // Helpers

  /// Turns server errors into words a person can act on.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseException catch (error) {
      throw YogaException(switch (error.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'The email or password is not right.',
        'email-already-in-use' =>
          'This email is already enrolled. Please log in.',
        'invalid-email' => 'Please enter a valid email.',
        'weak-password' => 'Please choose a longer password.',
        'too-many-requests' => 'Too many tries. Please wait a few minutes.',
        'network-request-failed' ||
        'unavailable' => 'Cannot reach the server. Check your internet.',
        'permission-denied' => 'Sorry, that is not allowed.',
        _ => 'Something went wrong (${error.code}). Please try again.',
      });
    }
  }

  void _requireTeacher() {
    if (_user.value?.isTeacher != true) {
      throw const YogaException('Only the teacher can do this.');
    }
  }

  Future<Student> _currentStudent() async {
    final user = _user.value;
    if (user == null || user.isTeacher) {
      throw const YogaException('Please log in first.');
    }
    final data = (await _db.doc('students/${user.id}').get()).data();
    if (data == null) throw const YogaException('Please log in first.');
    return _studentFrom(user.id, data);
  }

  Student _studentFrom(String id, Map<String, dynamic> data) => Student(
    id: id,
    name: data['name'] as String,
    email: data['email'] as String,
    accessGranted: data['accessGranted'] as bool,
    accessEnds: data['accessEnds'] == null
        ? null
        : DateTime.parse(data['accessEnds'] as String),
    blocked: data['blocked'] as bool,
  );

  YogaClass _classFrom(String id, Map<String, dynamic> data) => YogaClass(
    id: id,
    title: data['title'] as String,
    start: (data['start'] as Timestamp).toDate().toUtc(),
    capacity: data['capacity'] as int,
    description: data['description'] as String,
    cancelled: data['cancelled'] as bool,
  );

  Future<({YogaClass yogaClass, int bookedCount})> _findClass(String id) async {
    final data = (await _db.doc('classes/$id').get()).data();
    if (data == null) throw const YogaException('Class not found.');
    return (
      yogaClass: _classFrom(id, data),
      bookedCount: data['bookedCount'] as int,
    );
  }

  /// Only classes that are not over, soonest first.
  Future<List<({YogaClass yogaClass, int bookedCount})>> _upcoming() async {
    final now = DateTime.now();
    final found = await _db
        .collection('classes')
        .where(
          'start',
          isGreaterThan: Timestamp.fromDate(now.subtract(classLength)),
        )
        .orderBy('start')
        .get();
    final counts = {
      for (final doc in found.docs) doc.id: doc.data()['bookedCount'] as int,
    };
    final classes = [
      for (final doc in found.docs) _classFrom(doc.id, doc.data()),
    ];
    return [
      for (final c in upcoming(classes, now))
        (yogaClass: c, bookedCount: counts[c.id]!),
    ];
  }

  DocumentReference<Map<String, dynamic>> _booking(
    String uid,
    String classId,
  ) => _db.doc('students/$uid/bookings/$classId');

  Future<Set<String>> _bookedIds() async {
    final user = _user.value;
    if (user == null || user.isTeacher) return const {};
    final found = await _db.collection('students/${user.id}/bookings').get();
    return {for (final doc in found.docs) doc.id};
  }

  Future<String?> _link(String classId, String name) async {
    final doc = await _db.doc('classes/$classId/private/$name').get();
    return doc.data()?['link'] as String?;
  }

  ClassListing _listing(
    ({YogaClass yogaClass, int bookedCount}) found,
    Set<String> booked, {
    String? joinLink,
    String? trialLink,
  }) => ClassListing(
    yogaClass: found.yogaClass,
    bookedCount: found.bookedCount,
    isBooked: booked.contains(found.yogaClass.id),
    joinLink: joinLink,
    trialLink: trialLink,
  );
}
