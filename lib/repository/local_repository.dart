import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../config.dart';
import '../logic/access_rules.dart';
import '../logic/booking_rules.dart';
import '../logic/calendar.dart';
import '../logic/trial_rules.dart';
import '../models/student.dart';
import '../models/yoga_class.dart';
import 'storage.dart';
import 'yoga_repository.dart';

const _teacher = AppUser(id: 'teacher', name: 'Teacher', isTeacher: true);

/// Practice version: all data lives on this one device and there are no
/// passwords. Good for trying the app, not for real students.
class LocalRepository implements YogaRepository {
  LocalRepository._(this._storage, this._now);

  final Storage _storage;
  final DateTime Function() _now;

  final _classes = <String, YogaClass>{};
  final _links = <String, String>{};
  final _trialLinks = <String, String>{};

  /// One free trial per device in this practice version.
  Trial? _trial;
  final _students = <String, Student>{};

  /// Class id -> ids of the students who booked it.
  final _bookings = <String, Set<String>>{};
  int _lastId = 0;

  final _user = ValueNotifier<AppUser?>(null);

  @override
  ValueListenable<AppUser?> get user => _user;

  static Future<LocalRepository> open(
    Storage storage, {
    DateTime Function() now = DateTime.now,
    bool addSampleClasses = true,
  }) async {
    final repository = LocalRepository._(storage, now);
    final text = await storage.read();
    if (text != null) {
      repository._load(jsonDecode(text) as Map<String, dynamic>);
    } else if (addSampleClasses) {
      await repository._addSamples();
    }
    return repository;
  }

  // Accounts

  @override
  Future<void> enroll({required String name, required String email}) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanName.isEmpty) throw const YogaException('Please enter your name.');
    if (!cleanEmail.contains('@')) {
      throw const YogaException('Please enter a valid email.');
    }
    if (cleanEmail == demoTeacherEmail || _byEmail(cleanEmail) != null) {
      throw const YogaException(
        'This email is already enrolled. Please log in.',
      );
    }
    final student = Student(id: _newId(), name: cleanName, email: cleanEmail);
    _students[student.id] = student;
    _user.value = AppUser(id: student.id, name: student.name);
    await _save();
  }

  @override
  Future<void> logIn(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail == demoTeacherEmail) {
      _user.value = _teacher;
    } else {
      final student = _byEmail(cleanEmail);
      if (student == null) {
        throw const YogaException(
          'We could not find that email. Please enroll first.',
        );
      }
      _user.value = AppUser(id: student.id, name: student.name);
    }
    await _save();
  }

  @override
  Future<void> logOut() async {
    _user.value = null;
    await _save();
  }

  // Students

  @override
  Future<List<ClassListing>> upcomingClasses() async => [
    for (final c in upcoming(_classes.values, _now())) _listing(c),
  ];

  @override
  Future<MyClasses> myClasses() async {
    final student = _currentStudent();
    final now = _now();
    final booked = upcoming(
      _classes.values,
      now,
    ).where((c) => _isBooked(c.id, student.id));
    return MyClasses(
      status: accessStatus(student, now),
      accessEnds: student.accessEnds,
      classes: [
        for (final c in booked)
          _listing(
            c,
            joinLink:
                canSeeJoinLink(
                  student: student,
                  yogaClass: c,
                  isBooked: true,
                  now: now,
                )
                ? _links[c.id]
                : null,
          ),
      ],
    );
  }

  @override
  Future<String?> whyCannotBook(String classId) async =>
      _problem(_currentStudent(), _findClass(classId));

  @override
  Future<String?> joinLinkFor(String classId) async {
    final student = _currentStudent();
    final allowed = canSeeJoinLink(
      student: student,
      yogaClass: _findClass(classId),
      isBooked: _isBooked(classId, student.id),
      now: _now(),
    );
    return allowed ? _links[classId] : null;
  }

  @override
  Future<TrialInfo> trialFor(String classId) async {
    final yogaClass = _findClass(classId);
    if (!_mayTry()) return const TrialInfo(TrialState.notOffered);
    final link = _trialLinks[classId] ?? '';
    final state = trialState(
      yogaClass: yogaClass,
      hasTrialLink: link.isNotEmpty,
      trial: _trial,
      now: _now(),
    );
    if (state != TrialState.running) return TrialInfo(state);
    return TrialInfo(state, link: link, ends: trialEnds(_trial!, yogaClass));
  }

  @override
  Future<void> startTrial(String classId) async {
    final info = await trialFor(classId);
    if (info.state == TrialState.running) return;
    if (info.state != TrialState.available) {
      throw const YogaException('The free trial is not available now.');
    }
    _trial = Trial(classId: classId, startedAt: _now().toUtc());
    await _save();
  }

  @override
  Future<void> book(String classId) async {
    final student = _currentStudent();
    final problem = _problem(student, _findClass(classId));
    if (problem != null) throw YogaException(problem);
    _bookings.putIfAbsent(classId, () => {}).add(student.id);
    await _save();
  }

  @override
  Future<void> cancelBooking(String classId) async {
    _bookings[classId]?.remove(_currentStudent().id);
    await _save();
  }

  // Teacher

  @override
  Future<List<ClassListing>> teacherClasses() async {
    _requireTeacher();
    return [
      for (final c in upcoming(_classes.values, _now()))
        _listing(c, joinLink: _links[c.id], trialLink: _trialLinks[c.id]),
    ];
  }

  @override
  Future<void> saveClass({
    String? id,
    required String title,
    required DateTime start,
    required int capacity,
    required String description,
    required String joinLink,
    String trialLink = '',
  }) async {
    _requireTeacher();
    if (title.trim().isEmpty) {
      throw const YogaException('Please enter a title.');
    }
    if (capacity < 1) {
      throw const YogaException('Capacity must be at least 1.');
    }
    final old = id == null ? null : _findClass(id);
    final booked = old == null ? 0 : _bookedCount(old.id);
    if (capacity < booked) {
      throw YogaException(
        '$booked students have booked, so capacity cannot be lower.',
      );
    }
    // An unchanged time may be in the past (fixing the link during a class).
    final timeChanged = old == null || !old.start.isAtSameMomentAs(start);
    if (timeChanged && !start.isAfter(_now())) {
      throw const YogaException('Please choose a time in the future.');
    }
    if (trialLink.trim().isNotEmpty && trialLink.trim() == joinLink.trim()) {
      throw const YogaException(
        'The free trial needs its own link, not the class join link.',
      );
    }
    final classId = old?.id ?? _newId();
    _classes[classId] = YogaClass(
      id: classId,
      title: title.trim(),
      start: start.toUtc(),
      capacity: capacity,
      description: description.trim(),
      cancelled: old?.cancelled ?? false,
    );
    _links[classId] = joinLink.trim();
    _trialLinks[classId] = trialLink.trim();
    await _save();
  }

  @override
  Future<void> cancelClass(String classId) async {
    _requireTeacher();
    _classes[classId] = _findClass(classId).copyWith(cancelled: true);
    await _save();
  }

  @override
  Future<List<Student>> students() async {
    _requireTeacher();
    return _students.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  @override
  Future<void> setAccess(
    String studentId, {
    required bool accessGranted,
    required DateTime? accessEnds,
    required bool blocked,
  }) async {
    _requireTeacher();
    final student = _students[studentId];
    if (student == null) throw const YogaException('Student not found.');
    _students[studentId] = student.withAccess(
      accessGranted: accessGranted,
      accessEnds: accessEnds,
      blocked: blocked,
    );
    await _save();
  }

  // Helpers

  Student _currentStudent() {
    final student = _students[_user.value?.id];
    if (student == null) throw const YogaException('Please log in first.');
    return student;
  }

  void _requireTeacher() {
    if (_user.value?.isTeacher != true) {
      throw const YogaException('Only the teacher can do this.');
    }
  }

  /// Visitors, and students who have not been invited yet. Never the teacher,
  /// blocked students or students whose access ended.
  bool _mayTry() {
    final user = _user.value;
    if (user == null) return true;
    final student = _students[user.id];
    return student != null &&
        accessStatus(student, _now()) == AccessStatus.waiting;
  }

  YogaClass _findClass(String id) =>
      _classes[id] ?? (throw const YogaException('Class not found.'));

  Student? _byEmail(String email) =>
      _students.values.where((s) => s.email == email).firstOrNull;

  int _bookedCount(String classId) => _bookings[classId]?.length ?? 0;

  bool _isBooked(String classId, String? studentId) =>
      _bookings[classId]?.contains(studentId) ?? false;

  String? _problem(Student student, YogaClass yogaClass) => bookingProblem(
    student: student,
    yogaClass: yogaClass,
    bookedCount: _bookedCount(yogaClass.id),
    alreadyBooked: _isBooked(yogaClass.id, student.id),
    now: _now(),
  );

  ClassListing _listing(YogaClass c, {String? joinLink, String? trialLink}) =>
      ClassListing(
        yogaClass: c,
        bookedCount: _bookedCount(c.id),
        isBooked: _isBooked(c.id, _user.value?.id),
        joinLink: joinLink,
        trialLink: trialLink,
      );

  String _newId() => '${++_lastId}';

  Future<void> _addSamples() async {
    final today = _now();
    DateTime at(int days, int hour) =>
        DateTime(today.year, today.month, today.day + days, hour).toUtc();
    for (final (title, days, hour, description) in [
      ('Gentle morning flow', 1, 8, 'A slow start to wake up the body.'),
      ('Evening unwind', 3, 18, 'Soft stretches and quiet breathing.'),
      ('Strength and balance', 6, 10, 'Standing poses at a steady pace.'),
    ]) {
      final id = _newId();
      _classes[id] = YogaClass(
        id: id,
        title: title,
        start: at(days, hour),
        capacity: 12,
        description: description,
      );
    }
    await _save();
  }

  Future<void> _save() => _storage.write(
    jsonEncode({
      'lastId': _lastId,
      'userId': _user.value?.id,
      'classes': [for (final c in _classes.values) c.toJson()],
      'links': _links,
      'trialLinks': _trialLinks,
      'trial': _trial == null
          ? null
          : {
              'classId': _trial!.classId,
              'startedAt': _trial!.startedAt.toIso8601String(),
            },
      'students': [for (final s in _students.values) s.toJson()],
      'bookings': {
        for (final entry in _bookings.entries) entry.key: entry.value.toList(),
      },
    }),
  );

  void _load(Map<String, dynamic> json) {
    _lastId = json['lastId'] as int;
    for (final item in json['classes'] as List) {
      final c = YogaClass.fromJson(item as Map<String, dynamic>);
      _classes[c.id] = c;
    }
    _links.addAll((json['links'] as Map).cast<String, String>());
    // Missing in data saved before free trials existed.
    _trialLinks.addAll(
      ((json['trialLinks'] ?? {}) as Map).cast<String, String>(),
    );
    final trial = json['trial'] as Map?;
    if (trial != null) {
      _trial = Trial(
        classId: trial['classId'] as String,
        startedAt: DateTime.parse(trial['startedAt'] as String),
      );
    }
    for (final item in json['students'] as List) {
      final s = Student.fromJson(item as Map<String, dynamic>);
      _students[s.id] = s;
    }
    for (final entry in (json['bookings'] as Map).entries) {
      _bookings[entry.key as String] = (entry.value as List)
          .cast<String>()
          .toSet();
    }
    final userId = json['userId'] as String?;
    final student = _students[userId];
    if (userId == _teacher.id) {
      _user.value = _teacher;
    } else if (student != null) {
      _user.value = AppUser(id: student.id, name: student.name);
    }
  }
}
