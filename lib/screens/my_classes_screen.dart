import 'package:flutter/material.dart';

import '../config.dart';
import '../repository/yoga_repository.dart';
import '../logic/access_rules.dart';
import '../logic/reminder.dart';
import '../models/yoga_class.dart';
import '../ui/app_page.dart';
import '../ui/app_scope.dart';
import '../ui/join_link.dart';
import '../ui/widgets.dart';

class MyClassesScreen extends StatelessWidget {
  const MyClassesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.of(context);
    final user = repository.user.value;

    return AppPage(
      route: '/my-classes',
      children: [
        const Heading('My classes'),
        if (user == null) ...[
          const Message('Log in to see your classes.'),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton(
                onPressed: () => goTo(context, '/login'),
                child: const Text('Log in'),
              ),
              OutlinedButton(
                onPressed: () => goTo(context, '/enroll'),
                child: const Text('Enroll'),
              ),
            ],
          ),
        ] else if (user.isTeacher)
          const Message(
            'You are the teacher. Manage classes on the Admin page.',
          )
        else
          Loader<MyClasses>(
            load: repository.myClasses,
            builder: (context, mine, reload) {
              final warning = accessMessage(mine.status);
              final ends = mine.accessEnds;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (warning != null)
                    Message(
                      warning,
                      warning: mine.status != AccessStatus.waiting,
                    )
                  else if (ends != null)
                    Text('Your access runs until ${formatDay(context, ends)}.'),
                  const SizedBox(height: 12),
                  if (mine.classes.isEmpty) ...[
                    const Message('You have no booked classes yet.'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => goTo(context, '/calendar'),
                      child: const Text('Open the calendar'),
                    ),
                  ],
                  for (final listing in mine.classes)
                    ClassCard(
                      listing,
                      footer: _Footer(
                        listing: listing,
                        hasAccess: warning == null,
                        onCancelBooking: () async {
                          await attempt(
                            context,
                            () =>
                                repository.cancelBooking(listing.yogaClass.id),
                            done: 'Your booking is cancelled.',
                          );
                          reload();
                        },
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.listing,
    required this.hasAccess,
    required this.onCancelBooking,
  });

  final ClassListing listing;
  final bool hasAccess;
  final VoidCallback onCancelBooking;

  @override
  Widget build(BuildContext context) {
    final link = listing.joinLink ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (listing.yogaClass.cancelled)
          const Text('Your teacher cancelled this class.')
        else if (link.isNotEmpty) ...[
          JoinLink(link, label: '$meetingToolName join link'),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () =>
                openOutside(context, googleCalendarLink(listing.yogaClass)),
            icon: const Icon(Icons.notifications_active_outlined),
            label: const Text('Remind me (Google Calendar)'),
          ),
        ] else if (hasAccess)
          const Text('The join link is not ready yet. Check back soon.'),
        TextButton(
          onPressed: onCancelBooking,
          child: const Text('Cancel my booking'),
        ),
      ],
    );
  }
}
