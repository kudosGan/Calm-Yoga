/// One class on the schedule.
///
/// The join link is deliberately NOT part of this object. The public schedule
/// must never carry links; they are handed out one at a time after a check.
class YogaClass {
  const YogaClass({
    required this.id,
    required this.title,
    required this.start,
    required this.capacity,
    this.description = '',
    this.cancelled = false,
  });

  final String id;
  final String title;

  /// Stored in UTC. Screens show it in the viewer's own time zone.
  final DateTime start;
  final int capacity;
  final String description;
  final bool cancelled;

  /// An example shown while nothing is scheduled (see logic/samples.dart).
  bool get isSample => id.startsWith('sample-');

  YogaClass copyWith({bool? cancelled}) => YogaClass(
    id: id,
    title: title,
    start: start,
    capacity: capacity,
    description: description,
    cancelled: cancelled ?? this.cancelled,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'start': start.toUtc().toIso8601String(),
    'capacity': capacity,
    'description': description,
    'cancelled': cancelled,
  };

  factory YogaClass.fromJson(Map<String, dynamic> json) => YogaClass(
    id: json['id'] as String,
    title: json['title'] as String,
    start: DateTime.parse(json['start'] as String),
    capacity: json['capacity'] as int,
    description: json['description'] as String,
    cancelled: json['cancelled'] as bool,
  );
}

/// A class plus the facts a screen needs to show it.
class ClassListing {
  const ClassListing({
    required this.yogaClass,
    required this.bookedCount,
    required this.isBooked,
    this.joinLink,
    this.trialLink,
  });

  final YogaClass yogaClass;
  final int bookedCount;
  final bool isBooked;

  /// Only filled in for people who are allowed to see it.
  final String? joinLink;

  /// The free trial link. Only filled in on the teacher's own list.
  final String? trialLink;

  int get spotsLeft {
    final left = yogaClass.capacity - bookedCount;
    return left < 0 ? 0 : left;
  }
}
