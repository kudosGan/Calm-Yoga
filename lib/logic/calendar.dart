import '../config.dart';
import '../models/yoga_class.dart';

bool isOver(YogaClass yogaClass, DateTime now) =>
    !yogaClass.start.add(classLength).isAfter(now);

/// Classes that are not over yet, soonest first.
List<YogaClass> upcoming(Iterable<YogaClass> classes, DateTime now) =>
    classes.where((c) => !isOver(c, now)).toList()
      ..sort((a, b) => a.start.compareTo(b.start));

DateTime dayOf(DateTime time) {
  final local = time.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// The seven days, Sunday first, of the week holding [day].
List<DateTime> weekDays(DateTime day) {
  final sunday = day.day - day.weekday % 7;
  return [
    for (var i = 0; i < 7; i++) DateTime(day.year, day.month, sunday + i),
  ];
}

/// Whole weeks covering the month of [day], for a month table.
List<DateTime> monthDays(DateTime day) {
  final last = DateTime(day.year, day.month + 1, 0);
  var week = weekDays(DateTime(day.year, day.month));
  final days = [...week];
  while (week.last.isBefore(last)) {
    week = weekDays(
      DateTime(week.last.year, week.last.month, week.last.day + 1),
    );
    days.addAll(week);
  }
  return days;
}

/// Groups an already sorted list by the viewer's local day.
Map<DateTime, List<ClassListing>> groupByDay(List<ClassListing> listings) {
  final days = <DateTime, List<ClassListing>>{};
  for (final listing in listings) {
    days.putIfAbsent(dayOf(listing.yogaClass.start), () => []).add(listing);
  }
  return days;
}
