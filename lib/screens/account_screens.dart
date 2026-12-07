import 'package:flutter/material.dart';

import '../config.dart';
import '../ui/app_page.dart';
import '../ui/app_scope.dart';
import '../ui/widgets.dart';
import 'class_dialog.dart';

class EnrollScreen extends StatelessWidget {
  const EnrollScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const _AccountForm(route: '/enroll', enrolling: true);
}

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const _AccountForm(route: '/login', enrolling: false);
}

class _AccountForm extends StatefulWidget {
  const _AccountForm({required this.route, required this.enrolling});

  final String route;
  final bool enrolling;

  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final repository = AppScope.of(context);
    final ok = await attempt(
      context,
      () => widget.enrolling
          ? repository.enroll(name: _name.text, email: _email.text)
          : repository.logIn(_email.text),
    );
    if (!mounted) return;
    if (ok) {
      final teacher = repository.user.value!.isTeacher;
      if (!teacher &&
          ModalRoute.of(context)?.settings.arguments == returnToClass) {
        Navigator.of(context).pop();
      } else {
        goTo(context, teacher ? '/admin' : '/my-classes');
      }
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enrolling = widget.enrolling;
    return AppPage(
      route: widget.route,
      children: [
        Heading(enrolling ? 'Enroll' : 'Log in'),
        Message(
          'Practice version: there are no passwords yet, and everything is '
          'saved only on this device.'
          '${enrolling ? '' : '\nTeacher: use $demoTeacherEmail'}',
        ),
        const SizedBox(height: 16),
        if (enrolling) ...[
          TextField(
            controller: _name,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            decoration: const InputDecoration(labelText: 'Your name'),
          ),
          const SizedBox(height: 16),
        ],
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          onSubmitted: (_) => _submit(),
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(enrolling ? 'Enroll' : 'Log in'),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => goTo(context, enrolling ? '/login' : '/enroll'),
          child: Text(
            enrolling ? 'Already enrolled? Log in' : 'New here? Enroll',
          ),
        ),
      ],
    );
  }
}
