import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_failure.dart';
import '../../session/session.dart';
import '../../widgets/failure_view.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _login = TextEditingController();
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    try {
      await ref
          .read(sessionProvider.notifier)
          .signIn(_login.text, _password.text);
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      setState(() => _error = _messageFor(failure));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign in')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (ref.watch(sessionEndedProvider) && _error == null) ...[
            const Text('Your session has ended. Please sign in again.'),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: _login,
            decoration: const InputDecoration(
              labelText: 'Email or phone',
              hintText: '09…',
            ),
          ),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password'),
          ),
          if (_error case final error?) ...[
            const SizedBox(height: 16),
            Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(onPressed: _submit, child: const Text('Sign in')),
        ],
      ),
    );
  }

  String _messageFor(ApiFailure failure) => switch (failure) {
    Unauthorized() => 'Wrong email/phone or password.',
    _ => failureMessage(failure),
  };
}
