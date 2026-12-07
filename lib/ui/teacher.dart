import 'package:flutter/material.dart';

import '../config.dart';

/// The teacher's name with a capital letter, for headings.
final teacherHeading =
    '${teacherName[0].toUpperCase()}${teacherName.substring(1)}';

/// The quote the teacher lives by.
class Philosophy extends StatelessWidget {
  const Philosophy({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.only(left: 16),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: theme.colorScheme.primary, width: 4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '“$teacherPhilosophy”',
            style: theme.textTheme.bodyLarge?.copyWith(
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 8),
          const Text('— $teacherPhilosophySource'),
        ],
      ),
    );
  }
}
