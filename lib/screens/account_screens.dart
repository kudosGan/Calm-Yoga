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
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final repository = AppScope.of(context);
    final ok = await attempt(
      context,
      () => widget.enrolling
          ? repository.enroll(
              name: _name.text,
              email: _email.text,
              password: _password.text,
            )
          : repository.logIn(_email.text, _password.text),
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
    final practice = AppScope.of(context).isPractice;
    return AppPage(
      route: widget.route,
      children: [
        Heading(enrolling ? 'Enroll' : 'Log in'),
        if (practice) ...[
          Message(
            'Practice version: there are no passwords, and everything is '
            'saved only on this device.'
            '${enrolling ? '' : '\nTeacher: use $demoTeacherEmail'}',
          ),
          const SizedBox(height: 16),
        ] else if (enrolling) ...[
          const Text(
            'We keep your name and email so your teacher can invite you to '
            'classes.',
          ),
          const SizedBox(height: 16),
        ],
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
          onSubmitted: practice ? (_) => _submit() : null,
          textInputAction: practice
              ? TextInputAction.done
              : TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        if (!practice) ...[
          const SizedBox(height: 16),
          TextField(
            controller: _password,
            obscureText: true,
            autofillHints: [
              enrolling ? AutofillHints.newPassword : AutofillHints.password,
            ],
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Password',
              helperText: enrolling ? '8 or more letters or numbers' : null,
            ),
          ),
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(enrolling ? 'Enroll' : 'Log in'),
        ),
        if (!practice && !enrolling) ...[
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => attempt(
              context,
              () => AppScope.of(context).resetPassword(_email.text),
              done: 'If that email is enrolled, we have sent it a link.',
            ),
            child: const Text('Forgot password?'),
          ),
        ],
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
