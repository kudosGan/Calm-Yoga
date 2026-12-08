import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_app/logic/access_rules.dart';
import 'package:yoga_app/logic/booking_rules.dart';
import 'package:yoga_app/logic/calendar.dart';
import 'package:yoga_app/logic/install_address.dart';
import 'package:yoga_app/logic/reminder.dart';
import 'package:yoga_app/logic/trial_rules.dart';
import 'package:yoga_app/models/student.dart';
import 'package:yoga_app/models/yoga_class.dart';

final now = DateTime(2030, 3, 10, 12);

Student student({bool granted = true, bool blocked = false, DateTime? ends}) =>
    Student(
      id: '1',
      name: 'Asha',
      email: 'asha@example.com',
      accessGranted: granted,
      blocked: blocked,
      accessEnds: ends,
    );

YogaClass yogaClass({DateTime? start, bool cancelled = false}) => YogaClass(
  id: 'c',
  title: 'Flow',
  start: start ?? now.add(const Duration(days: 2)),
  capacity: 2,
  cancelled: cancelled,
);

void main() {
  group('access', () {
    test('new students wait, blocked wins over everything', () {
      expect(accessStatus(student(granted: false), now), AccessStatus.waiting);
      expect(accessStatus(student(blocked: true), now), AccessStatus.blocked);
    });

    test('the end date is the last day of access', () {
      final today = DateTime(2030, 3, 10);
      final yesterday = DateTime(2030, 3, 9);
      expect(accessStatus(student(ends: today), now), AccessStatus.active);
      expect(accessStatus(student(ends: yesterday), now), AccessStatus.expired);
    });
  });

  group('booking', () {
    String? problem(Student s, {YogaClass? c, int count = 0}) => bookingProblem(
      student: s,
      yogaClass: c ?? yogaClass(),
      bookedCount: count,
      alreadyBooked: false,
      now: now,
    );

    test('an active student can book', () {
      expect(problem(student()), isNull);
    });

    test('everyone else is refused', () {
      expect(problem(student(granted: false)), isNotNull);
      expect(problem(student(blocked: true)), isNotNull);
      expect(problem(student(ends: DateTime(2030, 3, 1))), isNotNull);
      // Access ends before the class day.
      expect(problem(student(ends: DateTime(2030, 3, 11))), isNotNull);
    });

    test('full, cancelled and started classes cannot be booked', () {
      expect(problem(student(), count: 2), 'This class is full.');
      expect(problem(student(), c: yogaClass(cancelled: true)), isNotNull);
      expect(problem(student(), c: yogaClass(start: now)), isNotNull);
    });

    test('only active, booked students see the link', () {
      bool sees(Student s, {bool booked = true}) => canSeeJoinLink(
        student: s,
        yogaClass: yogaClass(),
        isBooked: booked,
        now: now,
      );
      expect(sees(student()), isTrue);
      expect(sees(student(), booked: false), isFalse);
      expect(sees(student(blocked: true)), isFalse);
      expect(sees(student(ends: DateTime(2030, 3, 1))), isFalse);
    });

    test('unsafe links get no open button', () {
      expect(openableLink('https://meet.example.com/abc'), isNotNull);
      expect(openableLink('javascript:alert(1)'), isNull);
      expect(openableLink('room 12'), isNull);
    });
  });

  test('month and week tables cover whole weeks', () {
    final days = monthDays(DateTime(2030, 3, 15));
    expect(days.length % 7, 0);
    expect(days.first.weekday, DateTime.sunday);
    expect(days.first.isAfter(DateTime(2030, 3, 1)), isFalse);
    expect(days.last.isBefore(DateTime(2030, 3, 31)), isFalse);
    expect(weekDays(DateTime(2030, 3, 10)).first, DateTime(2030, 3, 10));
  });

  group('free trial', () {
    TrialState state(DateTime at, {Trial? trial, bool link = true}) =>
        trialState(
          yogaClass: yogaClass(start: now),
          hasTrialLink: link,
          trial: trial,
          now: at,
        );
    Duration minutes(int m) => Duration(minutes: m);

    test('opens shortly before class, only with a trial link', () {
      expect(state(now.subtract(minutes(30))), TrialState.tooEarly);
      expect(state(now.subtract(minutes(5))), TrialState.available);
      expect(state(now, link: false), TrialState.notOffered);
    });

    test('lasts 15 minutes and only once', () {
      final trial = Trial(classId: 'c', startedAt: now);
      expect(state(now.add(minutes(14)), trial: trial), TrialState.running);
      expect(state(now.add(minutes(15)), trial: trial), TrialState.used);
      final other = Trial(classId: 'x', startedAt: now);
      expect(state(now, trial: other), TrialState.used);
    });

    test('joining early still gives 15 minutes of class', () {
      final early = Trial(classId: 'c', startedAt: now.subtract(minutes(10)));
      expect(state(now.add(minutes(14)), trial: early), TrialState.running);
    });
  });

  test('the calendar reminder has the time but no join link', () {
    final link = googleCalendarLink(
      yogaClass(start: DateTime.utc(2030, 3, 12, 8)),
    );
    expect(link.queryParameters['dates'], '20300312T080000Z/20300312T093000Z');
    expect(link.queryParameters['details'], isNot(contains('http')));
  });

  test('the QR code only carries a public secure address', () {
    String? address(String current, {String configured = ''}) =>
        installAddress(configured: configured, current: Uri.parse(current));
    expect(address('http://localhost:5050/#/install'), isNull);
    expect(address('file:///C:/app'), isNull);
    expect(
      address('https://yoga.example.com/#/install'),
      'https://yoga.example.com/#/install',
    );
    expect(
      address('http://localhost/', configured: 'https://a.example.com'),
      'https://a.example.com#/install',
    );
  });

  test('upcoming keeps running classes and sorts by time', () {
    final running = yogaClass(start: now.subtract(const Duration(minutes: 30)));
    final over = yogaClass(start: now.subtract(const Duration(hours: 3)));
    final later = yogaClass();
    expect(upcoming([later, over, running], now), [running, later]);
  });
}
