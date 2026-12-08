/// Who is allowed in. firestore.rules applies these same rules on the server.
library;

import '../models/student.dart';

enum AccessStatus { active, waiting, expired, blocked }

DateTime _dateOnly(DateTime time) {
  final local = time.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// True if [time] falls on or before the student's last day of access.
bool accessCovers(Student student, DateTime time) {
  final ends = student.accessEnds;
  if (ends == null) return true;
  return !_dateOnly(time).isAfter(DateTime(ends.year, ends.month, ends.day));
}

AccessStatus accessStatus(Student student, DateTime now) {
  if (student.blocked) return AccessStatus.blocked;
  if (!student.accessGranted) return AccessStatus.waiting;
  if (!accessCovers(student, now)) return AccessStatus.expired;
  return AccessStatus.active;
}

/// A plain message for the student, or null when everything is fine.
String? accessMessage(AccessStatus status) => switch (status) {
  AccessStatus.active => null,
  AccessStatus.waiting =>
    'You are enrolled. You can book once your teacher sends your '
        'invitation.',
  AccessStatus.expired =>
    'Your access has ended. Please ask your teacher to renew it.',
  AccessStatus.blocked =>
    'Your access is blocked. Please contact your teacher.',
};
