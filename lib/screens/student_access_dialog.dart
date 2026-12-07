import 'package:flutter/material.dart';

import '../models/student.dart';
import '../ui/app_scope.dart';
import '../ui/widgets.dart';

class StudentAccessDialog extends StatefulWidget {
  const StudentAccessDialog({super.key, required this.student});

  final Student student;

  @override
  State<StudentAccessDialog> createState() => _StudentAccessDialogState();
}

class _StudentAccessDialogState extends State<StudentAccessDialog> {
  late bool _granted = widget.student.accessGranted;
  late DateTime? _ends = widget.student.accessEnds;
  late bool _blocked = widget.student.blocked;

  Future<void> _pickEnd() async {
    final now = DateTime.now();
    final current = _ends ?? DateTime(now.year, now.month + 1, now.day);
    final picked = await showDatePicker(
      context: context,
      helpText: 'Last day of access',
      initialDate: current,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null && mounted) setState(() => _ends = picked);
  }

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    final saved = await attempt(
      context,
      () => AppScope.of(context).setAccess(
        widget.student.id,
        accessGranted: _granted,
        accessEnds: _ends,
        blocked: _blocked,
      ),
      done: 'Access updated.',
    );
    if (saved && mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final ends = _ends;
    return AlertDialog(
      scrollable: true,
      title: Text(widget.student.name),
      content: SizedBox(
        width: 420,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              title: const Text('Grant access'),
              value: _granted,
              onChanged: (value) => setState(() => _granted = value),
            ),
            SwitchListTile(
              title: const Text('Blocked'),
              value: _blocked,
              onChanged: (value) => setState(() => _blocked = value),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _pickEnd,
              child: Text(
                ends == null
                    ? 'Set an end date'
                    : 'Ends ${formatDay(context, ends)}',
              ),
            ),
            if (ends != null)
              TextButton(
                onPressed: () => setState(() => _ends = null),
                child: const Text('Remove end date'),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
