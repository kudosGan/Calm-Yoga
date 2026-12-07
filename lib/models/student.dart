class Student {
  const Student({
    required this.id,
    required this.name,
    required this.email,
    this.accessGranted = false,
    this.accessEnds,
    this.blocked = false,
  });

  final String id;
  final String name;
  final String email;

  /// New students wait until the teacher turns this on.
  final bool accessGranted;

  /// Last day of access (date only). Null means no end date.
  final DateTime? accessEnds;
  final bool blocked;

  Student withAccess({
    required bool accessGranted,
    required DateTime? accessEnds,
    required bool blocked,
  }) => Student(
    id: id,
    name: name,
    email: email,
    accessGranted: accessGranted,
    accessEnds: accessEnds,
    blocked: blocked,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'accessGranted': accessGranted,
    'accessEnds': accessEnds?.toIso8601String(),
    'blocked': blocked,
  };

  factory Student.fromJson(Map<String, dynamic> json) => Student(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    accessGranted: json['accessGranted'] as bool,
    accessEnds: json['accessEnds'] == null
        ? null
        : DateTime.parse(json['accessEnds'] as String),
    blocked: json['blocked'] as bool,
  );
}

/// Who is logged in.
class AppUser {
  const AppUser({required this.id, required this.name, this.isTeacher = false});

  final String id;
  final String name;
  final bool isTeacher;
}
