import '../config.dart';
import '../models/yoga_class.dart';

/// While nothing is scheduled, two examples show how the calendar will look.
/// They are never saved and cannot be booked.
List<ClassListing> orSamples(List<ClassListing> classes, DateTime now) {
  if (classes.isNotEmpty || !showSampleClasses) return classes;

  ClassListing sample(
    int number,
    String title,
    int days,
    int hour,
    String about,
  ) => ClassListing(
    yogaClass: YogaClass(
      id: 'sample-$number',
      title: 'Sample: $title',
      start: DateTime(now.year, now.month, now.day + days, hour).toUtc(),
      capacity: 12,
      description: about,
    ),
    bookedCount: 0,
    isBooked: false,
  );

  return [
    sample(1, 'Gentle morning flow', 1, 8, 'A slow start to wake up the body.'),
    sample(2, 'Evening unwind', 3, 18, 'Soft stretches and quiet breathing.'),
  ];
}
