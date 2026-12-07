import 'package:flutter/material.dart';

import '../config.dart';
import '../ui/app_page.dart';
import '../ui/teacher.dart';

/// The teacher's profile. Opened from the card on the Home page.
class TeacherScreen extends StatelessWidget {
  const TeacherScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;

    final photo = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 591 / 783,
            child: Image.asset(
              'assets/images/teacher/portrait.jpg',
              fit: BoxFit.cover,
              semanticLabel: 'Photo of $teacherName, smiling',
            ),
          ),
        ),
      ),
    );

    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(teacherHeading, style: theme.headlineMedium),
        ),
        const SizedBox(height: 4),
        Text('Yoga teacher at $siteName', style: theme.bodyLarge),
        const SizedBox(height: 24),
        Text('Philosophy', style: theme.titleLarge),
        const SizedBox(height: 12),
        const Philosophy(),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            FilledButton(
              onPressed: () => goTo(context, '/calendar'),
              child: const Text('See classes'),
            ),
            OutlinedButton.icon(
              onPressed: () => goTo(context, '/'),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back to Home'),
            ),
          ],
        ),
      ],
    );

    return AppPage(
      route: '/teacher',
      children: [
        LayoutBuilder(
          builder: (context, box) => box.maxWidth >= 600
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: photo),
                    const SizedBox(width: 32),
                    Expanded(child: words),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [photo, const SizedBox(height: 20), words],
                ),
        ),
      ],
    );
  }
}
