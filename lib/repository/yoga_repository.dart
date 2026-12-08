import 'package:flutter/foundation.dart';

import '../logic/access_rules.dart';
import '../logic/trial_rules.dart';
import '../models/student.dart';
import '../models/yoga_class.dart';

/// A problem we can show to the person as it is.
class YogaException implements Exception {
  const YogaException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Everything on the student's own page.
class MyClasses {
  const MyClasses({
    required this.status,
    required this.accessEnds,
    required this.classes,
  });

  final AccessStatus status;
  final DateTime? accessEnds;

  /// Booked classes. `joinLink` is null unless the student may see it.
  final List<ClassListing> classes;
}

/// Whether this person can taste a class for free.
class TrialInfo {
  const TrialInfo(this.state, {this.link, this.ends});

  final TrialState state;

  /// Filled in only while the free time is running.
  final String? link;
  final DateTime? ends;
}

/// The only door between the screens and the data. FirebaseRepository is the
/// real server; LocalRepository is the practice version.
abstract class YogaRepository {
  ValueListenable<AppUser?> get user;

  /// True when data stays on this one device and there are no passwords.
  bool get isPractice;

  Future<void> enroll({
    required String name,
    required String email,
    String password = '',
  });
  Future<void> logIn(String email, [String password = '']);

  /// Emails a link for choosing a new password.
  Future<void> resetPassword(String email);
  Future<void> logOut();

  /// Public schedule. Never contains join links.
  Future<List<ClassListing>> upcomingClasses();
  Future<MyClasses> myClasses();
  Future<void> book(String classId);
  Future<void> cancelBooking(String classId);

  /// Why the logged-in student cannot book, or null if they can.
  Future<String?> whyCannotBook(String classId);

  /// The class link, only if the logged-in student may see it.
  Future<String?> joinLinkFor(String classId);

  /// Free trial, for visitors and students still waiting for an invitation.
  Future<TrialInfo> trialFor(String classId);
  Future<void> startTrial(String classId);

  // Teacher only.
  Future<List<ClassListing>> teacherClasses();
  Future<void> saveClass({
    String? id,
    required String title,
    required DateTime start,
    required int capacity,
    required String description,
    required String joinLink,
    String trialLink = '',
  });
  Future<void> cancelClass(String classId);
  Future<List<Student>> students();
  Future<void> setAccess(
    String studentId, {
    required bool accessGranted,
    required DateTime? accessEnds,
    required bool blocked,
  });
}
