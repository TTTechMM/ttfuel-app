import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_failure.dart';
import '../../l10n/l10n.dart';
import '../../widgets/failure_view.dart';
import 'password_reset.dart';

/// Asks for a Password Reset Link by email. Only owners get one; the answer
/// is the same either way, so it never reveals who has an account.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  static const location = '/sign-in/forgot-password';

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();
  ApiFailure? _failure;
  bool _sending = false;
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _sending = true;
      _failure = null;
    });
    try {
      await ref.read(passwordResetApiProvider).requestLink(_email.text);
      if (mounted) setState(() => _sent = true);
    } on ApiFailure catch (failure) {
      if (mounted) setState(() => _failure = failure);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final failure = _failure;
    final emailError = failure is Rejected ? failure.errorFor('email') : null;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.resetPassword)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: _sent
            ? [
                Text(l10n.resetLinkSent(passwordResetLinkMinutes)),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => context.go('/sign-in'),
                  child: Text(l10n.backToSignIn),
                ),
              ]
            : [
                Text(l10n.forgotPasswordExplained),
                const SizedBox(height: 16),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: l10n.email,
                    errorText: emailError,
                  ),
                ),
                if (failure != null && emailError == null) ...[
                  const SizedBox(height: 16),
                  Text(
                    failureMessage(l10n, failure),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(l10n.managersAskOwner),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _sending ? null : _submit,
                  child: Text(l10n.sendResetLink),
                ),
              ],
      ),
    );
  }
}
