import 'package:flutter/material.dart';

import '../config.dart';
import '../models/yoga_class.dart';
import '../ui/app_scope.dart';
import '../ui/widgets.dart';

/// Add a class, or edit the one in [listing]. A new class starts on [day] if
/// given, otherwise tomorrow.
class ClassForm extends StatefulWidget {
  const ClassForm({super.key, this.listing, this.day});

  final ClassListing? listing;
  final DateTime? day;

  @override
  State<ClassForm> createState() => _ClassFormState();
}

class _ClassFormState extends State<ClassForm> {
  late final YogaClass? _old = widget.listing?.yogaClass;
  late final _title = TextEditingController(text: _old?.title);
  late final _capacity = TextEditingController(text: '${_old?.capacity ?? 12}');
  late final _description = TextEditingController(text: _old?.description);
  late final _link = TextEditingController(text: widget.listing?.joinLink);
  late final _trialLink = TextEditingController(
    text: widget.listing?.trialLink,
  );
  late DateTime _start = _old?.start.toLocal() ?? _morning(widget.day);
  bool _busy = false;

  static DateTime _morning(DateTime? day) {
    final now = DateTime.now();
    return day == null
        ? DateTime(now.year, now.month, now.day + 1, 9)
        : DateTime(day.year, day.month, day.day, 9);
  }

  @override
  void dispose() {
    _title.dispose();
    _capacity.dispose();
    _description.dispose();
    _link.dispose();
    _trialLink.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: _start.isBefore(now) ? _start : now,
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _start = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _start.hour,
        _start.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_start),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _start = DateTime(
        _start.year,
        _start.month,
        _start.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final navigator = Navigator.of(context);
    final saved = await attempt(
      context,
      () => AppScope.of(context).saveClass(
        id: _old?.id,
        title: _title.text,
        start: _start,
        capacity: int.tryParse(_capacity.text.trim()) ?? 0,
        description: _description.text,
        joinLink: _link.text,
        trialLink: _trialLink.text,
      ),
      done: 'Class saved.',
    );
    if (!mounted) return;
    if (saved) {
      navigator.pop();
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16);
    return AlertDialog(
      scrollable: true,
      title: Text(_old == null ? 'Add class' : 'Edit class'),
      content: SizedBox(
        width: 420,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            gap,
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today),
              label: Text(formatDay(context, _start)),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _pickTime,
              icon: const Icon(Icons.schedule),
              label: Text(formatTime(context, _start)),
            ),
            gap,
            TextField(
              controller: _capacity,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Capacity'),
            ),
            gap,
            TextField(
              controller: _description,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            gap,
            TextField(
              controller: _link,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Join link',
                helperText:
                    'Paste the $meetingToolName link. You can add it later.',
                helperMaxLines: 2,
              ),
            ),
            gap,
            TextField(
              controller: _trialLink,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Free trial link (optional)',
                helperText:
                    'A separate link that $meetingToolName closes after 15 '
                    'minutes. Anyone can get it.',
                helperMaxLines: 3,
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
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
