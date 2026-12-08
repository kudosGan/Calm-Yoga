import 'package:flutter/material.dart';

import '../repository/yoga_repository.dart';
import '../models/yoga_class.dart';

String formatDay(BuildContext context, DateTime time) =>
    MaterialLocalizations.of(context).formatFullDate(time.toLocal());

String formatTime(BuildContext context, DateTime time) =>
    TimeOfDay.fromDateTime(time.toLocal()).format(context);

/// Loads data once when the page opens, and again only after `reload`.
class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder});

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, VoidCallback reload)
  builder;

  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  late Future<T> _future = widget.load();

  void _reload() {
    if (!mounted) return;
    setState(() {
      _future = widget.load();
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Message('${snapshot.error}', warning: true);
      }
      if (!snapshot.hasData) {
        return const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('Loading…')),
        );
      }
      return widget.builder(context, snapshot.data as T, _reload);
    },
  );
}

/// Runs an action and shows the reason if it is refused.
Future<bool> attempt(
  BuildContext context,
  Future<void> Function() action, {
  String? done,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    if (done != null) messenger.showSnackBar(SnackBar(content: Text(done)));
    return true;
  } on YogaException catch (error) {
    messenger.showSnackBar(SnackBar(content: Text(error.message)));
    return false;
  }
}

class Heading extends StatelessWidget {
  const Heading(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 16),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.headlineSmall),
    ),
  );
}

class Message extends StatelessWidget {
  const Message(this.text, {super.key, this.warning = false});

  final String text;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: warning ? colors.errorContainer : colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 17,
            color: warning
                ? colors.onErrorContainer
                : colors.onSecondaryContainer,
          ),
        ),
      ),
    );
  }
}

/// A class shown as a card. [footer] holds any buttons.
class ClassCard extends StatelessWidget {
  const ClassCard(this.listing, {super.key, this.onTap, this.footer});

  final ClassListing listing;
  final VoidCallback? onTap;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final c = listing.yogaClass;
    final spots = c.isSample
        ? 'Example only'
        : c.cancelled
        ? 'Cancelled'
        : listing.isBooked
        ? 'You are booked'
        : listing.spotsLeft == 0
        ? 'Full'
        : '${listing.spotsLeft} of ${c.capacity} places left';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.title, style: theme.titleLarge),
              const SizedBox(height: 4),
              Text(
                '${formatDay(context, c.start)} at '
                '${formatTime(context, c.start)}',
              ),
              const SizedBox(height: 4),
              Text(spots, style: const TextStyle(fontWeight: FontWeight.w600)),
              if (footer != null) ...[const SizedBox(height: 12), footer!],
            ],
          ),
        ),
      ),
    );
  }
}
