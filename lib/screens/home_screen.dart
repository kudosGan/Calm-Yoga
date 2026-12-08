import 'package:flutter/material.dart';

import '../config.dart';
import '../logic/samples.dart';
import '../models/student.dart';
import '../models/yoga_class.dart';
import '../ui/app_page.dart';
import '../ui/app_scope.dart';
import '../ui/teacher_avatar.dart';
import '../ui/widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.of(context);

    return AppPage(
      route: '/',
      children: [
        const _TopPicture(),
        const SizedBox(height: 16),
        const _Description(),
        const SizedBox(height: 32),
        const Heading('Upcoming classes'),
        Loader<List<ClassListing>>(
          load: repository.upcomingClasses,
          builder: (context, classes, _) {
            final next = orSamples(
              classes,
              DateTime.now(),
            ).where((c) => !c.yogaClass.cancelled).take(3).toList();
            if (next.isEmpty) {
              return const Message('No classes are scheduled yet.');
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final listing in next)
                  ClassCard(listing, onTap: () => goTo(context, '/calendar')),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        const _Gallery(),
      ],
    );
  }
}

/// First container: the temple sculpture with the welcome title underneath.
class _TopPicture extends StatelessWidget {
  const _TopPicture();

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Not too tall, so the buttons below stay in sight.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Stack(
              children: [
                const _Picture(
                  'assets/images/temple_lotus.jpg',
                  'Carved stone temple sculpture of a woman in the lotus pose',
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: IconButton(
                    tooltip: 'Meet your teacher',
                    padding: EdgeInsets.zero,
                    onPressed: () => goTo(context, '/teacher'),
                    icon: const CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.white,
                      child: TeacherAvatar(radius: 37),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: Text(
              welcomeTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Second container: the description and the main buttons.
class _Description extends StatelessWidget {
  const _Description();

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.of(context);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              welcomeText,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            ValueListenableBuilder<AppUser?>(
              valueListenable: repository.user,
              builder: (context, user, _) => Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: user == null
                    ? [
                        FilledButton(
                          onPressed: () => goTo(context, '/enroll'),
                          child: const Text('Enroll'),
                        ),
                        OutlinedButton(
                          onPressed: () => goTo(context, '/login'),
                          child: const Text('Log in'),
                        ),
                      ]
                    : [
                        FilledButton(
                          onPressed: () => goTo(
                            context,
                            user.isTeacher ? '/admin' : '/my-classes',
                          ),
                          child: Text(user.isTeacher ? 'Manage' : 'My classes'),
                        ),
                      ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two more poses: side by side when there is room, stacked on phones.
class _Gallery extends StatelessWidget {
  const _Gallery();

  @override
  Widget build(BuildContext context) {
    const gold = _Picture(
      'assets/images/gold_lotus.jpg',
      'Gold figurine of a woman sitting in the lotus pose',
    );
    const bronze = _Picture(
      'assets/images/bronze_cobra.jpg',
      'Bronze sculpture of a woman in the cobra pose',
    );
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth >= 600
          ? const Row(
              children: [
                Expanded(child: gold),
                SizedBox(width: 16),
                Expanded(child: bronze),
              ],
            )
          : const Column(children: [gold, SizedBox(height: 16), bronze]),
    );
  }
}

/// A picture with soft rounded corners.
class _Picture extends StatelessWidget {
  const _Picture(this.asset, this.description);

  final String asset;
  final String description;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: AspectRatio(
      aspectRatio: 3 / 2,
      child: Image.asset(asset, fit: BoxFit.cover, semanticLabel: description),
    ),
  );
}
