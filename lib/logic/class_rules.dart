/// What is wrong with a class the teacher is saving, or null if it is fine.
/// [oldStart] is null for a new class.
String? classProblem({
  required String title,
  required DateTime start,
  required DateTime? oldStart,
  required int capacity,
  required int booked,
  required String joinLink,
  required String trialLink,
  required DateTime now,
}) {
  if (title.trim().isEmpty) return 'Please enter a title.';
  if (capacity < 1) return 'Capacity must be at least 1.';
  if (capacity < booked) {
    return '$booked students have booked, so capacity cannot be lower.';
  }
  // An unchanged time may be in the past (fixing the link during a class).
  final timeChanged = oldStart == null || !oldStart.isAtSameMomentAs(start);
  if (timeChanged && !start.isAfter(now)) {
    return 'Please choose a time in the future.';
  }
  if (trialLink.trim().isNotEmpty && trialLink.trim() == joinLink.trim()) {
    return 'The free trial needs its own link, not the class join link.';
  }
  return null;
}
