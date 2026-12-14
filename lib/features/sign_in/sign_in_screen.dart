import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_failure.dart';
import '../../l10n/l10n.dart';
import '../../session/session.dart';
import '../../widgets/failure_view.dart';
import '../app_version/version_footer.dart';
import 'forgot_password_screen.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _login = TextEditingController();
  final _password = TextEditingController();
  ApiFailure? _failure;

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _failure = null);
    try {
      await ref
          .read(sessionProvider.notifier)
          .signIn(_login.text, _password.text);
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      setState(() => _failure = failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.signIn)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(
                'assets/branding/logo_primary.png',
                height: 120,
                semanticLabel: l10n.appTitle,
              ),
            ),
          ),
          const SizedBox(height: 24),
          if (ref.watch(sessionEndedProvider) && _failure == null) ...[
            Text(l10n.sessionEnded),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: _login,
            decoration: InputDecoration(
              labelText: l10n.emailOrPhone,
              hintText: l10n.emailOrPhoneHint,
            ),
          ),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: InputDecoration(labelText: l10n.password),
          ),
          if (_failure case final failure?) ...[
            const SizedBox(height: 16),
            Text(
              _messageFor(l10n, failure),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(onPressed: _submit, child: Text(l10n.signIn)),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => context.push(ForgotPasswordScreen.location),
            child: Text(l10n.forgotPassword),
          ),
          Text(
            l10n.managersAskOwner,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          const VersionFooter(),
        ],
      ),
    );
  }

  String _messageFor(L10n l10n, ApiFailure failure) => switch (failure) {
    Unauthorized() => l10n.wrongCredentials,
    _ => failureMessage(l10n, failure),
  };
}
