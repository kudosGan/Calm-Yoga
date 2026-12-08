import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_app/app.dart';
import 'package:yoga_app/config.dart';
import 'package:yoga_app/repository/local_repository.dart';
import 'package:yoga_app/repository/storage.dart';

const sizes = {
  'phone': Size(360, 740),
  'tablet': Size(820, 1180),
  'desktop': Size(1440, 900),
};

void setSize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

Future<LocalRepository> pumpApp(WidgetTester tester) async {
  final repository = await LocalRepository.open(MemoryStorage());
  await tester.pumpWidget(YogaApp(repository: repository));
  await tester.pumpAndSettle();
  return repository;
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder menu(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is NavigationBar || w is NavigationRail),
  matching: find.text(label),
);

void main() {
  for (final MapEntry(key: name, value: size) in sizes.entries) {
    testWidgets('every page fits a $name', (tester) async {
      setSize(tester, size);
      final repository = await pumpApp(tester);
      for (final email in [null, demoTeacherEmail]) {
        if (email != null) await repository.logIn(email);
        for (final page in [
          'Home',
          'Calendar',
          'Poses',
          'Teacher',
          'My classes',
          'Admin',
        ]) {
          await tap(tester, menu(page));
          expect(tester.takeException(), isNull, reason: page);
        }
      }
    });
  }

  testWidgets('enroll, get access, book and see the link', (tester) async {
    setSize(tester, sizes['phone']!);
    final repository = await pumpApp(tester);

    await tap(tester, find.widgetWithText(FilledButton, 'Enroll'));
    await tester.enterText(find.byType(TextField).first, 'Asha');
    await tester.enterText(find.byType(TextField).last, 'asha@example.com');
    await tap(tester, find.widgetWithText(FilledButton, 'Enroll'));
    expect(find.textContaining('sends your invitation'), findsOneWidget);

    // Teacher adds a link and grants access through the screens' repository.
    final studentId = repository.user.value!.id;
    await repository.logIn(demoTeacherEmail);
    final first = (await repository.teacherClasses()).first.yogaClass;
    await repository.saveClass(
      id: first.id,
      title: first.title,
      start: first.start,
      capacity: first.capacity,
      description: first.description,
      joinLink: 'https://meet.example.com/room',
    );
    await repository.setAccess(
      studentId,
      accessGranted: true,
      accessEnds: null,
      blocked: false,
    );
    await repository.logIn('asha@example.com');

    await tap(tester, menu('Calendar'));
    await tap(tester, find.text(first.title));
    await tap(tester, find.text('Book this class'));
    // The pop-up now opens the class and offers a reminder.
    expect(find.text('Join class'), findsOneWidget);
    expect(find.text('Remind me (Google Calendar)'), findsOneWidget);
    await tap(tester, find.text('Close'));
    await tap(tester, menu('My classes'));
    expect(find.text('https://meet.example.com/room'), findsOneWidget);
    expect(find.text('Join class'), findsOneWidget);
  });

  testWidgets('teacher adds a class and blocks a student', (tester) async {
    setSize(tester, sizes['phone']!);
    final repository = await pumpApp(tester);
    await repository.enroll(name: 'Asha', email: 'asha@example.com');
    await repository.logIn(demoTeacherEmail);

    await tap(tester, menu('Admin'));
    await tap(tester, find.text('Add class'));
    await tester.enterText(find.byType(TextField).first, 'Sunset stretch');
    await tap(tester, find.text('Save'));
    expect(
      (await repository.teacherClasses()).map((c) => c.yogaClass.title),
      contains('Sunset stretch'),
    );

    await tap(tester, find.text('Students'));
    await tap(tester, find.text('Manage access'));
    await tap(tester, find.text('Grant access'));
    await tap(tester, find.text('Save'));
    expect(find.text('Has access'), findsOneWidget);
    await tap(tester, find.text('Block'));
    expect(find.text('Blocked'), findsOneWidget);
  });

  testWidgets('calendar shows month and week tables', (tester) async {
    for (final size in sizes.values) {
      setSize(tester, size);
      await pumpApp(tester);
      await tap(tester, menu('Calendar'));
      expect(find.byType(Table), findsOneWidget);
      await tap(tester, find.text('Week'));
      // One row of day names and one row of days.
      expect(tester.widget<Table>(find.byType(Table)).children, hasLength(2));
      await tap(tester, find.byTooltip('Next week'));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a visitor logs in from a class and comes back', (tester) async {
    setSize(tester, sizes['phone']!);
    final repository = await pumpApp(tester);
    await repository.enroll(name: 'Asha', email: 'asha@example.com');
    await repository.logOut();
    final title = (await repository.upcomingClasses()).first.yogaClass.title;

    await tap(tester, menu('Calendar'));
    await tap(tester, find.text(title));
    await tap(tester, find.widgetWithText(FilledButton, 'Log in'));
    await tester.enterText(find.byType(TextField), 'asha@example.com');
    await tap(tester, find.widgetWithText(FilledButton, 'Log in'));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('sends your invitation'), findsOneWidget);
  });

  testWidgets('a pose thumbnail opens the larger picture', (tester) async {
    for (final size in sizes.values) {
      setSize(tester, size);
      await pumpApp(tester);
      await tap(tester, menu('Poses'));
      await tap(tester, find.text('7. Cobra'));
      expect(find.text('Bhujangasana'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Arrows, swiping and arrow keys move without closing.
      await tap(tester, find.byTooltip('Next picture'));
      expect(find.text('Adho Mukha Svanasana'), findsOneWidget);
      await tap(tester, find.byTooltip('Previous picture'));
      expect(find.text('Bhujangasana'), findsOneWidget);
      // A short swipe, less than one picture wide on a phone.
      await tester.fling(find.byType(PageView), const Offset(-200, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Adho Mukha Svanasana'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('Bhujangasana'), findsOneWidget);
      await tap(tester, find.text('Close'));
      expect(find.text('Crow'), findsOneWidget);
      await tap(tester, find.text('Bridge'));
      expect(find.text('Setu Bandhasana'), findsOneWidget);
      await tap(tester, find.text('Close'));
      await tap(tester, find.text('Back to Home').last);
      expect(find.text('Upcoming classes'), findsOneWidget);
    }
  });

  testWidgets('home opens the teacher profile with the philosophy', (
    tester,
  ) async {
    for (final size in sizes.values) {
      setSize(tester, size);
      await pumpApp(tester);
      await tap(tester, find.byTooltip('Meet your teacher'));
      expect(find.text('Philosophy'), findsOneWidget);
      expect(find.textContaining('friend as well as'), findsOneWidget);
      expect(find.text('— Bhagavad Gita 6.5'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tap(tester, find.text('Back to Home'));
      expect(find.text('Upcoming classes'), findsOneWidget);
    }
  });

  testWidgets('get the app explains installing; no code when local', (
    tester,
  ) async {
    setSize(tester, sizes['phone']!);
    await pumpApp(tester);
    await tap(tester, find.byTooltip('Get the app'));
    expect(find.textContaining('once the website is online'), findsOneWidget);
    expect(find.text('Android'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty schedule shows two samples nobody can book', (
    tester,
  ) async {
    setSize(tester, sizes['phone']!);
    final repository = await LocalRepository.open(
      MemoryStorage(),
      addSampleClasses: false,
    );
    await tester.pumpWidget(YogaApp(repository: repository));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sample:'), findsNWidgets(2));

    await tap(tester, menu('Calendar'));
    await tap(tester, find.textContaining('Sample: Gentle').last);
    await tap(tester, find.textContaining('Sample: Gentle').last);
    expect(find.textContaining('This is a sample'), findsOneWidget);
    expect(find.text('Book this class'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('only the teacher can add a class from the calendar', (
    tester,
  ) async {
    setSize(tester, sizes['phone']!);
    final repository = await pumpApp(tester);
    await tap(tester, menu('Calendar'));
    expect(find.text('Add class on this day'), findsNothing);

    await repository.logIn(demoTeacherEmail);
    await tester.pumpAndSettle();
    await tap(tester, find.text('Add class on this day'));
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Sunrise');
    await tap(tester, find.text('Save'));
    expect(find.textContaining('Sunrise'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
