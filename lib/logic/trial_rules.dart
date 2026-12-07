/// The free taste of a class for people who do not have access yet.
///
/// The app only decides when to hand out the separate trial link. Ending the
/// meeting after the time is up is the meeting tool's job.
library;

import '../config.dart';
import '../models/yoga_class.dart';
import 'calendar.dart';

/// The one free trial a person has started.
class Trial {
  const Trial({required this.classId, required this.startedAt});

  final String classId;
  final DateTime startedAt;
}

enum TrialState { notOffered, tooEarly, available, running, used }

/// The free minutes count from joining, or from the start if they join early.
DateTime trialEnds(Trial trial, YogaClass yogaClass) {
  final from = trial.startedAt.isAfter(yogaClass.start)
      ? trial.startedAt
      : yogaClass.start;
  return from.add(trialLength);
}

TrialState trialState({
  required YogaClass yogaClass,
  required bool hasTrialLink,
  required Trial? trial,
  required DateTime now,
}) {
  if (!hasTrialLink || yogaClass.cancelled || isOver(yogaClass, now)) {
    return TrialState.notOffered;
  }
  if (trial != null) {
    final running =
        trial.classId == yogaClass.id &&
        now.isBefore(trialEnds(trial, yogaClass));
    return running ? TrialState.running : TrialState.used;
  }
  if (now.isBefore(yogaClass.start.subtract(trialEarlyEntry))) {
    return TrialState.tooEarly;
  }
  return TrialState.available;
}
