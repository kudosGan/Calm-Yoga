import 'dart:async';

import 'package:flutter/material.dart';

import '../config.dart';
import '../logic/reminder.dart';
import '../logic/trial_rules.dart';
import '../models/yoga_class.dart';
import '../repository/yoga_repository.dart';
import '../ui/app_scope.dart';
import '../ui/join_link.dart';
import '../ui/widgets.dart';

/// What the logged-in (or not) person can do with one class.
class _Options {
  const _Options({this.problem, this.joinLink, required this.trial});

  final String? problem;
  final String? joinLink;
  final TrialInfo trial;
}

/// Class details, opened by tapping a class in the calendar.
class ClassDialog extends StatefulWidget {
  const ClassDialog(this.listing, {super.key});

  final ClassListing listing;

  @override
  State<ClassDialog> createState() => _ClassDialogState();
}

class _ClassDialogState extends State<ClassDialog> {
  late bool _booked = widget.listing.isBooked;
  bool _busy = false;
  int _version = 0;
  Timer? _trialTimer;

  YogaClass get _class => widget.listing.yogaClass;

  @override
  void dispose() {
    _trialTimer?.cancel();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() => _version++);
  }

  Future<_Options> _load() async {
    final repository = AppScope.of(context);
    final user = repository.user.value;
    final isStudent = user != null && !user.isTeacher;
    final trial = await repository.trialFor(_class.id);
    // When the free time is up, ask them to enroll.
    _trialTimer?.cancel();
    final ends = trial.ends;
    if (trial.state == TrialState.running && ends != null) {
      _trialTimer = Timer(ends.difference(DateTime.now()), _refresh);
    }
    return _Options(
      trial: trial,
      problem: isStudent ? await repository.whyCannotBook(_class.id) : null,
      joinLink: isStudent ? await repository.joinLinkFor(_class.id) : null,
    );
  }

  /// Log in or enroll, then come back to this class.
  Future<void> _signIn(String route) async {
    final navigator = Navigator.of(context);
    final repository = AppScope.of(context);
    await navigator.pushNamed(route, arguments: returnToClass);
    if (!mounted) return;
    final user = repository.user.value;
    if (user != null) {
      final classes = await repository.upcomingClasses();
      if (!mounted) return;
      _booked = classes.any((c) => c.yogaClass.id == _class.id && c.isBooked);
    }
    _refresh();
  }

  Future<void> _book() async {
    setState(() => _busy = true);
    final booked = await attempt(
      context,
      () => AppScope.of(context).book(_class.id),
      done: 'Booked!',
    );
    if (!mounted) return;
    _busy = false;
    if (booked) _booked = true;
    _refresh();
  }

  Future<void> _startTrial() async {
    await attempt(context, () => AppScope.of(context).startTrial(_class.id));
    _refresh();
  }

  List<Widget> _trialSection(TrialInfo trial) {
    final minutes = trialLength.inMinutes;
    return switch (trial.state) {
      TrialState.notOffered => const [],
      TrialState.tooEarly => [
        Message(
          'Try this class free for $minutes minutes. Come back when it is '
          'about to start.',
        ),
      ],
      TrialState.available => [
        OutlinedButton(
          onPressed: _startTrial,
          child: Text('Try $minutes minutes free'),
        ),
      ],
      TrialState.running => [
        Message(
          'Your free time ends at ${formatTime(context, trial.ends!)}. '
          'Enroll to keep practising.',
        ),
        JoinLink(trial.link!, label: 'Free trial link'),
      ],
      TrialState.used => const [
        Message(
          'You have used your free trial. Enroll, and join once your teacher '
          'sends your invitation.',
        ),
      ],
    };
  }

  List<Widget> _actions(_Options options) {
    final user = AppScope.of(context).user.value;
    if (user == null) {
      return [
        ..._trialSection(options.trial),
        const Text('Log in to book and join this class.'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton(
              onPressed: () => _signIn('/login'),
              child: const Text('Log in'),
            ),
            OutlinedButton(
              onPressed: () => _signIn('/enroll'),
              child: const Text('Enroll'),
            ),
          ],
        ),
      ];
    }
    if (user.isTeacher) {
      return const [Message('You are logged in as the teacher.')];
    }

    final reminder = OutlinedButton.icon(
      onPressed: () => openOutside(context, googleCalendarLink(_class)),
      icon: const Icon(Icons.notifications_active_outlined),
      label: const Text('Remind me (Google Calendar)'),
    );
    if (_booked) {
      final link = options.joinLink ?? '';
      return [
        if (link.isNotEmpty)
          JoinLink(link, label: '$meetingToolName join link')
        else
          // Either the link is not added yet, or access has stopped.
          Message(
            options.problem == null ||
                    options.problem == 'You have already booked this class.'
                ? 'You are booked. The join link is not ready yet.'
                : options.problem!,
          ),
        if (!_class.cancelled) reminder,
      ];
    }
    return [
      if (options.problem == null)
        FilledButton(
          onPressed: _busy ? null : _book,
          child: const Text('Book this class'),
        )
      else
        Message(options.problem!),
      ..._trialSection(options.trial),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final c = _class;
    return AlertDialog(
      scrollable: true,
      title: Text(c.title),
      content: SizedBox(
        width: 420,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${formatDay(context, c.start)} at '
              '${formatTime(context, c.start)}',
            ),
            const SizedBox(height: 4),
            Text(
              c.isSample
                  ? 'Example only'
                  : c.cancelled
                  ? 'Cancelled'
                  : '${widget.listing.spotsLeft} of ${c.capacity} places left',
            ),
            if (c.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(c.description),
            ],
            const SizedBox(height: 12),
            if (c.isSample)
              const Message(
                'This is a sample to show how classes look. Real classes '
                'appear here once your teacher adds them.',
              )
            else
              Loader<_Options>(
                key: ValueKey(_version),
                load: _load,
                builder: (context, options, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final widget in _actions(options))
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: widget,
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

/// Marks a log-in or enroll page that should go back when it is done.
const returnToClass = 'return-to-class';
