// Checks the real repository and firestore.rules against a LOCAL copy of
// Firebase. Nothing online is touched. Run with:  node tool/server_check.mjs
// ignore_for_file: avoid_print
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:yoga_app/logic/access_rules.dart';
import 'package:yoga_app/logic/trial_rules.dart';
import 'package:yoga_app/repository/firebase_repository.dart';
import 'package:yoga_app/repository/yoga_repository.dart';

const project = 'demo-yoga';
const password = 'practice-only-1';

int failures = 0;

void check(String what, bool ok) {
  if (!ok) failures++;
  print('CHECK ${ok ? 'ok  ' : 'FAIL'} $what');
}

/// The server itself must say no.
Future<void> denied(String what, Future<Object?> Function() action) async {
  try {
    await action();
    check('server refuses: $what', false);
  } on FirebaseException catch (error) {
    check('server refuses: $what', error.code == 'permission-denied');
  }
}

/// The app must say no, with a message.
Future<void> refused(String what, Future<void> Function() action) async {
  try {
    await action();
    check('app refuses: $what', false);
  } on YogaException {
    check('app refuses: $what', true);
  }
}

Future<void> run() async {
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'demo-key',
      appId: '1:1:web:1',
      messagingSenderId: '1',
      projectId: project,
    ),
  );
  final auth = FirebaseAuth.instance;
  final db = FirebaseFirestore.instance;
  await auth.useAuthEmulator('127.0.0.1', 9099);
  db.useFirestoreEmulator('127.0.0.1', 8080);
  await auth.signOut();
  final app = await FirebaseRepository.open(auth, db);

  // The teacher signs up, then is listed by hand (as in the console).
  await app.enroll(name: 'T', email: 't@example.com', password: password);
  final teacherId = auth.currentUser!.uid;
  final made = await http.patch(
    Uri.parse(
      'http://127.0.0.1:8080/v1/projects/$project/databases/(default)'
      '/documents/teachers/$teacherId',
    ),
    headers: {'Authorization': 'Bearer owner'},
    body: '{"fields":{}}',
  );
  check('teacher listed', made.statusCode == 200);
  await app.logOut();
  await app.logIn('t@example.com', password);
  check('teacher is recognised', app.user.value!.isTeacher);

  final soon = DateTime.now().add(const Duration(minutes: 5));
  await app.saveClass(
    title: 'Small class',
    start: soon,
    capacity: 1,
    description: '',
    joinLink: 'https://example.com/join',
    trialLink: 'https://example.com/trial',
  );
  await app.saveClass(
    title: 'Next week',
    start: DateTime.now().add(const Duration(days: 7)),
    capacity: 5,
    description: '',
    joinLink: 'https://example.com/join2',
  );
  final classes = await app.teacherClasses();
  final small = classes.first.yogaClass.id;
  final later = classes.last.yogaClass.id;
  check('teacher sees links', classes.first.joinLink!.endsWith('/join'));
  await app.logOut();

  // A visitor who has not enrolled.
  final public = await app.upcomingClasses();
  check('visitor sees schedule', public.length == 2);
  check('schedule has no links', public.every((c) => c.joinLink == null));
  final joinDoc = db.doc('classes/$small/private/join');
  final trialDoc = db.doc('classes/$small/private/trial');
  await denied('visitor reads join link', joinDoc.get);
  await denied('visitor reads trial link', trialDoc.get);
  check(
    'visitor is offered the trial',
    (await app.trialFor(small)).state == TrialState.available,
  );
  await app.startTrial(small);
  final running = await app.trialFor(small);
  check('trial gives the trial link', running.link!.endsWith('/trial'));
  check('visitor still not logged in', app.user.value == null);
  await denied('trial reads join link', joinDoc.get);
  final trialId = auth.currentUser!.uid;
  await denied(
    'a second free trial',
    () => db.doc('trials/$trialId').set({
      'classId': small,
      'startedAt': FieldValue.serverTimestamp(),
    }),
  );

  // The same visitor enrolls.
  await app.enroll(name: 'Asha', email: 'a@example.com', password: password);
  final asha = auth.currentUser!.uid;
  check('enrolling keeps the trial record', asha == trialId);
  check(
    'new student waits for access',
    (await app.myClasses()).status == AccessStatus.waiting,
  );
  await refused('booking while waiting', () => app.book(small));
  final me = db.doc('students/$asha');
  await denied(
    'student grants own access',
    () => me.update({'accessGranted': true}),
  );
  await denied(
    'student makes self teacher',
    () => db.doc('teachers/$asha').set({}),
  );
  await denied('student lists students', db.collection('students').get);
  await denied(
    'student reads another student',
    db.doc('students/$teacherId').get,
  );
  await denied(
    'student edits a class',
    () => db.doc('classes/$small').update({'title': 'x'}),
  );
  await denied(
    'student writes a link',
    () => joinDoc.set({'link': 'https://bad.example'}),
  );
  await app.logOut();

  // The teacher grants access.
  await app.logIn('t@example.com', password);
  check('teacher sees the student', (await app.students()).length == 1);
  await app.setAccess(
    asha,
    accessGranted: true,
    accessEnds: null,
    blocked: false,
  );
  await app.logOut();

  await app.logIn('a@example.com', password);
  await denied('join link before booking', joinDoc.get);
  await denied(
    'booking without counting it',
    () => me.collection('bookings').doc(small).set({
      'bookedAt': FieldValue.serverTimestamp(),
    }),
  );
  await denied(
    'counting without a booking',
    () => db.doc('classes/$small').update({'bookedCount': 1}),
  );
  await app.book(small);
  check(
    'booked student gets link',
    (await app.joinLinkFor(small))!.endsWith('/join'),
  );
  check('place is counted', (await app.upcomingClasses()).first.spotsLeft == 0);
  await app.cancelBooking(small);
  check('place is freed', (await app.upcomingClasses()).first.spotsLeft == 1);
  await app.book(small);
  await app.book(later);
  check('my classes', (await app.myClasses()).classes.length == 2);
  await app.logOut();

  // A second student cannot take a full class.
  await app.enroll(name: 'Ben', email: 'b@example.com', password: password);
  final ben = auth.currentUser!.uid;
  await app.logOut();
  await app.logIn('t@example.com', password);
  await app.setAccess(
    ben,
    accessGranted: true,
    accessEnds: null,
    blocked: false,
  );
  await app.logOut();
  await app.logIn('b@example.com', password);
  await refused('a full class', () => app.book(small));
  await denied(
    'forcing into a full class',
    () => (db.batch()
          ..set(db.doc('students/$ben/bookings/$small'), {
            'bookedAt': FieldValue.serverTimestamp(),
          })
          ..update(db.doc('classes/$small'), {'bookedCount': 2}))
        .commit(),
  );
  await app.logOut();

  // Blocked, then expired.
  for (final (label, ends, blocked) in [
    ('blocked', null, true),
    ('expired', DateTime.now().subtract(const Duration(days: 2)), false),
  ]) {
    await app.logIn('t@example.com', password);
    await app.setAccess(
      asha,
      accessGranted: true,
      accessEnds: ends,
      blocked: blocked,
    );
    await app.logOut();
    await app.logIn('a@example.com', password);
    check('$label: no join link', await app.joinLinkFor(small) == null);
    await denied('$label student reads join link', joinDoc.get);
    await denied('$label student reads trial link', trialDoc.get);
    await app.cancelBooking(later);
    await refused('$label student books', () => app.book(later));
    await denied(
      '$label student forces a booking',
      () => (db.batch()
            ..set(me.collection('bookings').doc(later), {
              'bookedAt': FieldValue.serverTimestamp(),
            })
            ..update(db.doc('classes/$later'), {'bookedCount': 1}))
          .commit(),
    );
    await app.logOut();
  }

  // The teacher can still edit and cancel.
  await app.logIn('t@example.com', password);
  await app.saveClass(
    id: small,
    title: 'Renamed',
    start: soon,
    capacity: 3,
    description: '',
    joinLink: 'https://example.com/new',
  );
  await app.cancelClass(small);
  final edited = (await app.teacherClasses()).first;
  check(
    'teacher edits and cancels',
    edited.yogaClass.cancelled && edited.bookedCount == 1,
  );
  await app.logOut();
  await refused('wrong password', () => app.logIn('a@example.com', 'nope-nope'));
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await run();
  } catch (error, stack) {
    check('stopped early: $error\n$stack', false);
  }
  print('DONE failures=$failures');
}
