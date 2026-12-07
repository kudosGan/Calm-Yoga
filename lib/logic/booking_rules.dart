import '../models/student.dart';
import '../models/yoga_class.dart';
import 'access_rules.dart';

/// Why this student cannot book this class, or null if they can.
String? bookingProblem({
  required Student student,
  required YogaClass yogaClass,
  required int bookedCount,
  required bool alreadyBooked,
  required DateTime now,
}) {
  final noAccess = accessMessage(accessStatus(student, now));
  if (noAccess != null) return noAccess;
  if (yogaClass.cancelled) return 'This class has been cancelled.';
  if (!yogaClass.start.isAfter(now)) return 'This class has already started.';
  if (alreadyBooked) return 'You have already booked this class.';
  if (!accessCovers(student, yogaClass.start)) {
    return 'Your access ends before the day of this class.';
  }
  if (bookedCount >= yogaClass.capacity) return 'This class is full.';
  return null;
}

bool canSeeJoinLink({
  required Student student,
  required YogaClass yogaClass,
  required bool isBooked,
  required DateTime now,
}) =>
    isBooked &&
    !yogaClass.cancelled &&
    accessStatus(student, now) == AccessStatus.active &&
    accessCovers(student, yogaClass.start);

/// Links are plain text. We only offer an "open" button for ordinary addresses,
/// never for ones that could run code or open local files.
Uri? openableLink(String text) {
  final uri = Uri.tryParse(text.trim());
  if (uri == null || !uri.hasScheme) return null;
  const unsafe = {'javascript', 'data', 'file', 'vbscript'};
  return unsafe.contains(uri.scheme) ? null : uri;
}
