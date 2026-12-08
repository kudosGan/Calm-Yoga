import 'package:flutter/material.dart';

import '../logic/calendar.dart';
import '../logic/samples.dart';
import '../models/student.dart';
import '../models/yoga_class.dart';
import '../ui/app_page.dart';
import '../ui/app_scope.dart';
import '../ui/widgets.dart';
import 'class_dialog.dart';
import 'class_form.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.of(context);

    return AppPage(
      route: '/calendar',
      children: [
        const Heading('Calendar'),
        const Text('Times are shown in your own time zone.'),
        const SizedBox(height: 16),
        // One request; moving between months and weeks needs no more.
        Loader<List<ClassListing>>(
          load: repository.upcomingClasses,
          builder: (context, classes, reload) => _Schedule(
            classes: orSamples(classes, DateTime.now()),
            reload: reload,
          ),
        ),
      ],
    );
  }
}

const _weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

class _Schedule extends StatefulWidget {
  const _Schedule({required this.classes, required this.reload});

  final List<ClassListing> classes;
  final VoidCallback reload;

  @override
  State<_Schedule> createState() => _ScheduleState();
}

class _ScheduleState extends State<_Schedule> {
  bool _weekView = false;

  /// Starts on the day of the next class.
  late DateTime _selected = dayOf(
    widget.classes.firstOrNull?.yogaClass.start ?? DateTime.now(),
  );

  Future<void> _open(ClassListing listing) async {
    await showDialog<void>(
      context: context,
      builder: (_) => ClassDialog(listing),
    );
    widget.reload();
  }

  Future<void> _addClass() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ClassForm(day: _selected),
    );
    widget.reload();
  }

  void _move(int step) => setState(() {
    _selected = _weekView
        ? DateTime(_selected.year, _selected.month, _selected.day + 7 * step)
        : DateTime(_selected.year, _selected.month + step);
  });

  @override
  Widget build(BuildContext context) {
    final byDay = groupByDay(widget.classes);
    final labels = MaterialLocalizations.of(context);
    final week = weekDays(_selected);
    final title = _weekView
        ? '${labels.formatShortMonthDay(week.first)} - '
              '${labels.formatShortMonthDay(week.last)}'
        : labels.formatMonthYear(_selected);
    final unit = _weekView ? 'week' : 'month';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Month')),
            ButtonSegment(value: true, label: Text('Week')),
          ],
          selected: {_weekView},
          onSelectionChanged: (value) =>
              setState(() => _weekView = value.first),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            IconButton(
              tooltip: 'Previous $unit',
              onPressed: () => _move(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: 'Next $unit',
              onPressed: () => _move(1),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Center(
          child: TextButton(
            onPressed: () => setState(() => _selected = dayOf(DateTime.now())),
            child: const Text('Today'),
          ),
        ),
        _DayGrid(
          days: _weekView ? week : monthDays(_selected),
          month: _weekView ? null : _selected.month,
          selected: _selected,
          byDay: byDay,
          onSelect: (day) => setState(() => _selected = day),
          onOpen: _open,
        ),
        const SizedBox(height: 16),
        Text(
          formatDay(context, _selected),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        // The teacher can plan from here. Past days take no new classes.
        ValueListenableBuilder<AppUser?>(
          valueListenable: AppScope.of(context).user,
          builder: (context, user, _) =>
              user?.isTeacher == true &&
                  !_selected.isBefore(dayOf(DateTime.now()))
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FilledButton.icon(
                    onPressed: _addClass,
                    icon: const Icon(Icons.add),
                    label: const Text('Add class on this day'),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        if (byDay[_selected] == null) const Message('No classes on this day.'),
        for (final listing in byDay[_selected] ?? <ClassListing>[])
          ClassCard(listing, onTap: () => _open(listing)),
      ],
    );
  }
}

/// A month or a week as a table of day boxes. Wide screens show class names in
/// the boxes; phones show how many classes there are, listed below when tapped.
class _DayGrid extends StatelessWidget {
  const _DayGrid({
    required this.days,
    required this.month,
    required this.selected,
    required this.byDay,
    required this.onSelect,
    required this.onOpen,
  });

  final List<DateTime> days;

  /// Days outside this month are greyed. Null in the week view.
  final int? month;
  final DateTime selected;
  final Map<DateTime, List<ClassListing>> byDay;
  final ValueChanged<DateTime> onSelect;
  final ValueChanged<ClassListing> onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final today = dayOf(DateTime.now());

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 600;

        Widget cell(DateTime day) {
          final classes = byDay[day] ?? <ClassListing>[];
          final inMonth = month == null || day.month == month;
          return Semantics(
            button: true,
            selected: day == selected,
            label: '${formatDay(context, day)}, ${classes.length} classes',
            child: InkWell(
              onTap: () => onSelect(day),
              child: Container(
                constraints: BoxConstraints(minHeight: wide ? 92 : 56),
                padding: const EdgeInsets.all(4),
                color: day == selected ? colors.secondaryContainer : null,
                child: Column(
                  crossAxisAlignment: wide
                      ? CrossAxisAlignment.stretch
                      : CrossAxisAlignment.center,
                  children: [
                    Text(
                      '${day.day}',
                      style: TextStyle(
                        fontWeight: day == today ? FontWeight.w900 : null,
                        decoration: day == today
                            ? TextDecoration.underline
                            : null,
                        color: inMonth ? null : colors.outline,
                      ),
                    ),
                    if (wide)
                      for (final listing in classes)
                        InkWell(
                          onTap: () => onOpen(listing),
                          child: Container(
                            margin: const EdgeInsets.only(top: 4),
                            padding: const EdgeInsets.all(4),
                            color: colors.primaryContainer,
                            child: Text(
                              '${formatTime(context, listing.yogaClass.start)}'
                              ' ${listing.yogaClass.title}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: colors.onPrimaryContainer,
                                decoration: listing.yogaClass.cancelled
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                        )
                    else if (classes.isNotEmpty)
                      CircleAvatar(
                        radius: 10,
                        backgroundColor: colors.primary,
                        child: Text(
                          '${classes.length}',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.onPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }

        return Table(
          border: TableBorder.all(color: colors.outlineVariant),
          children: [
            TableRow(
              children: [
                for (final name in _weekdays)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
            for (var i = 0; i < days.length; i += 7)
              TableRow(
                children: [for (final day in days.sublist(i, i + 7)) cell(day)],
              ),
          ],
        );
      },
    );
  }
}
