import 'package:flutter/material.dart';

/// The teacher's face in a circle: the logo of the app.
class TeacherAvatar extends StatelessWidget {
  const TeacherAvatar({super.key, required this.radius});

  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundImage: const AssetImage('assets/images/teacher/avatar.jpg'),
  );
}
