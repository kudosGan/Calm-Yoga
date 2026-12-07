import 'package:flutter/material.dart';

import '../logic/access_rules.dart';
import '../logic/reminder.dart';
import '../models/student.dart';
import '../models/yoga_class.dart';
import '../ui/app_page.dart';
import '../ui/app_scope.dart';
import '../ui/join_link.dart';
import '../ui/widgets.dart';
import 'class_form.dart';
import 'student_access_dialog.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  bool _showStudents = false;

  @override
  Widget build(BuildContext context) {
    if (AppScope.of(context).user.value?.isTeacher != true) {
      return AppPage(
        route: '/admin',
        children: [
          const Heading('Admin'),
          const Message('This page is for the teacher only.'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => goTo(context, '/login'),
            child: const Text('Teacher log in'),
          ),
        ],
      );
    }

    return AppPage(
      route: '/admin',
      children: [
        const Heading('Admin'),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Classes')),
            ButtonSegment(value: true, label: Text('Students')),
          ],
          selected: {_showStudents},
          onSelectionChanged: (value) =>
              setState(() => _showStudents = value.first),
        ),
        const SizedBox(height: 16),
        // Only the visible list is loaded.
        if (_showStudents) const _Students() else const _Classes(),
      ],
    );
  }
}

class _Classes extends StatelessWidget {
  const _Classes();

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.of(context);

    return Loader<List<ClassListing>>(
      load: repository.teacherClasses,
      builder: (context, classes, reload) {
        Future<void> edit(ClassListing? listing) async {
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (_) => ClassForm(listing: listing),
          );
          reload();
        }

        Future<void> cancel(YogaClass c) async {
          final sure = await showDialog<bool>(
            context: context,
            builder: (dialog) => AlertDialog(
              title: Text('Cancel "${c.title}"?'),
              content: const Text(
                'Booked students will see it as cancelled. '
                'This cannot be undone.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialog).pop(false),
                  child: const Text('Keep class'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialog).pop(true),
                  child: const Text('Cancel class'),
                ),
              ],
            ),
          );
          if (sure != true || !context.mounted) return;
          await attempt(context, () => repository.cancelClass(c.id));
          reload();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              onPressed: () => edit(null),
              icon: const Icon(Icons.add),
              label: const Text('Add class'),
            ),
            const SizedBox(height: 16),
            if (classes.isEmpty) const Message('No upcoming classes.'),
            for (final listing in classes)
              ClassCard(
                listing,
                footer: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${listing.bookedCount} booked. '
                      '${(listing.joinLink ?? '').isEmpty ? 'No join link yet.' : 'Join link added.'}',
                    ),
                    if (!listing.yogaClass.cancelled)
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: () => edit(listing),
                            child: const Text('Edit'),
                          ),
                          TextButton(
                            onPressed: () => cancel(listing.yogaClass),
                            child: const Text('Cancel class'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Students extends StatelessWidget {
  const _Students();

  static String _describe(BuildContext context, Student student) {
    final ends = student.accessEnds;
    final until = ends == null ? '' : formatDay(context, ends);
    return switch (accessStatus(student, DateTime.now())) {
      AccessStatus.active =>
        ends == null ? 'Has access' : 'Has access until $until',
      AccessStatus.waiting => 'Waiting for your invitation',
      AccessStatus.expired => 'Access ended $until',
      AccessStatus.blocked => 'Blocked',
    };
  }

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.of(context);

    return Loader<List<Student>>(
      load: repository.students,
      builder: (context, students, reload) {
        if (students.isEmpty) {
          return const Message('No students have enrolled yet.');
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final student in students)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(student.email),
                      const SizedBox(height: 4),
                      Text(
                        _describe(context, student),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          if (accessStatus(student, DateTime.now()) ==
                              AccessStatus.waiting)
                            FilledButton.icon(
                              onPressed: () async {
                                final invited = await attempt(
                                  context,
                                  () => repository.setAccess(
                                    student.id,
                                    accessGranted: true,
                                    accessEnds: student.accessEnds,
                                    blocked: false,
                                  ),
                                  done: 'Access given. Send the email draft.',
                                );
                                if (invited && context.mounted) {
                                  await openOutside(
                                    context,
                                    invitationEmail(
                                      name: student.name,
                                      email: student.email,
                                    ),
                                  );
                                }
                                reload();
                              },
                              icon: const Icon(Icons.mail_outline),
                              label: const Text('Send invitation'),
                            ),
                          OutlinedButton(
                            onPressed: () async {
                              await showDialog<void>(
                                context: context,
                                builder: (_) =>
                                    StudentAccessDialog(student: student),
                              );
                              reload();
                            },
                            child: const Text('Manage access'),
                          ),
                          OutlinedButton(
                            onPressed: () async {
                              await attempt(
                                context,
                                () => repository.setAccess(
                                  student.id,
                                  accessGranted: student.accessGranted,
                                  accessEnds: student.accessEnds,
                                  blocked: !student.blocked,
                                ),
                              );
                              reload();
                            },
                            child: Text(student.blocked ? 'Unblock' : 'Block'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
