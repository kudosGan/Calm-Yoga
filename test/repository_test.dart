import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_app/config.dart';
import 'package:yoga_app/repository/local_repository.dart';
import 'package:yoga_app/repository/storage.dart';
import 'package:yoga_app/repository/yoga_repository.dart';
import 'package:yoga_app/logic/access_rules.dart';
import 'package:yoga_app/logic/trial_rules.dart';

const link = 'https://meet.example.com/room';

void main() {
  final now = DateTime(2030, 3, 10, 12);
  late MemoryStorage storage;
  late LocalRepository repository;

  Future<LocalRepository> open() =>
      LocalRepository.open(storage, now: () => now, addSampleClasses: false);

  Future<void> addClass({int capacity = 1}) => repository.saveClass(
    title: 'Flow',
    start: now.add(const Duration(days: 1)),
    capacity: capacity,
    description: '',
    joinLink: link,
  );

  setUp(() async {
    storage = MemoryStorage();
    repository = await open();
    await repository.logIn(demoTeacherEmail);
    await addClass();
  });

  /// Enrolls a student, then has the teacher grant access.
  Future<String> grantedStudent(String email) async {
    await repository.enroll(name: email, email: email);
    final id = repository.user.value!.id;
    await repository.logIn(demoTeacherEmail);
    await repository.setAccess(
      id,
      accessGranted: true,
      accessEnds: null,
      blocked: false,
    );
    await repository.logIn(email);
    return id;
  }

  Future<String> firstClassId() async =>
      (await repository.upcomingClasses()).first.yogaClass.id;

  test('the public schedule never carries join links', () async {
    expect((await repository.upcomingClasses()).first.joinLink, isNull);
  });

  test('booking shows the link, blocking hides it', () async {
    final id = await grantedStudent('a@example.com');
    await repository.book(await firstClassId());
    expect((await repository.myClasses()).classes.single.joinLink, link);

    await repository.logIn(demoTeacherEmail);
    await repository.setAccess(
      id,
      accessGranted: true,
      accessEnds: null,
      blocked: true,
    );
    await repository.logIn('a@example.com');
    final mine = await repository.myClasses();
    expect(mine.status, AccessStatus.blocked);
    expect(mine.classes.single.joinLink, isNull);
  });

  test('a full class refuses the next student', () async {
    await grantedStudent('a@example.com');
    await repository.book(await firstClassId());
    await grantedStudent('b@example.com');
    expect(
      repository.book(await firstClassId()),
      throwsA(isA<YogaException>()),
    );
  });

  test('students cannot use teacher actions', () async {
    await repository.enroll(name: 'A', email: 'a@example.com');
    expect(repository.students(), throwsA(isA<YogaException>()));
    expect(addClass(), throwsA(isA<YogaException>()));
  });

  test('only people without access get the trial link', () async {
    await repository.saveClass(
      title: 'Open class',
      start: now.add(const Duration(minutes: 5)),
      capacity: 5,
      description: '',
      joinLink: link,
      trialLink: 'https://meet.example.com/trial',
    );
    final id = (await repository.upcomingClasses()).first.yogaClass.id;
    // Not the teacher.
    expect((await repository.trialFor(id)).state, TrialState.notOffered);

    await repository.logOut();
    expect((await repository.trialFor(id)).link, isNull);
    await repository.startTrial(id);
    expect(
      (await repository.trialFor(id)).link,
      'https://meet.example.com/trial',
    );
    // The trial survives a restart, so it cannot be started twice.
    expect((await (await open()).trialFor(id)).state, TrialState.running);

    await grantedStudent('a@example.com');
    expect((await repository.trialFor(id)).state, TrialState.notOffered);
  });

  test('the same email cannot enroll twice', () async {
    await repository.enroll(name: 'A', email: 'a@example.com');
    expect(
      repository.enroll(name: 'A', email: ' A@Example.com '),
      throwsA(isA<YogaException>()),
    );
  });

  test('capacity cannot drop below the number booked', () async {
    await repository.logIn(demoTeacherEmail);
    await addClass(capacity: 2);
    final id = (await repository.upcomingClasses()).last.yogaClass.id;
    await grantedStudent('a@example.com');
    await repository.book(id);
    await grantedStudent('b@example.com');
    await repository.book(id);

    await repository.logIn(demoTeacherEmail);
    expect(
      repository.saveClass(
        id: id,
        title: 'Flow',
        start: now.add(const Duration(days: 1)),
        capacity: 1,
        description: '',
        joinLink: link,
      ),
      throwsA(isA<YogaException>()),
    );
  });

  test('data and login survive a restart', () async {
    await grantedStudent('a@example.com');
    await repository.book(await firstClassId());

    final again = await open();
    expect(again.user.value?.name, 'a@example.com');
    expect((await again.myClasses()).classes.single.joinLink, link);
  });
}
