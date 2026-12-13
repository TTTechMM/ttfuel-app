import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_failure.dart';
import '../../l10n/l10n.dart';
import '../../session/session.dart';
import '../../widgets/failure_view.dart';
import '../account/password_rules.dart';
import 'forgot_password_screen.dart';
import 'password_reset.dart';

/// Where a Password Reset Link opens the app: `https://<domain>` + this path
/// + `?token=…`. Android App Links hand it over (prod flavor only).
const resetPasswordLocation = '/ttfuel/reset-password';

/// Sets a new password from a Password Reset Link's [token]. Success signs
/// out every device, this one included, and leads to sign-in.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, required this.token});

  /// `null` or empty when the link came without one.
  final String? token;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  Rejected? _rejected;

  /// Errors found here before sending, keyed like the API's field errors.
  var _localErrors = <String, String>{};
  late bool _linkInvalid = widget.token?.isEmpty ?? true;
  bool _saving = false;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    final localErrors = newPasswordErrors(
      l10n,
      password: _password.text,
      confirmation: _confirmation.text,
      passwordKey: 'password',
      confirmationKey: 'passwordConfirmation',
    );
    if (_password.text.isEmpty) {
      localErrors['password'] = l10n.passwordTooShort(passwordMinLength);
    }
    setState(() => _localErrors = localErrors);
    if (localErrors.isNotEmpty) return;

    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() {
      _saving = true;
      _rejected = null;
    });
    try {
      await ref
          .read(passwordResetApiProvider)
          .confirm(widget.token!, _password.text);
      // The API has signed out every device; forget this one's tokens too.
      final session = ref.read(sessionProvider.notifier);
      if (ref.read(sessionProvider).value != null) await session.signOut();
      messenger.showSnackBar(SnackBar(content: Text(l10n.passwordResetDone)));
      router.go('/sign-in');
    } on Rejected catch (rejected) {
      if (!mounted) return;
      setState(() {
        _rejected = rejected;
        _linkInvalid = rejected.errorFor('token') != null;
      });
      if (rejected.errors.isEmpty) {
        messenger.showSnackBar(
          SnackBar(content: Text(failureMessage(l10n, rejected))),
        );
      }
    } on ApiFailure catch (failure) {
      messenger.showSnackBar(
        SnackBar(content: Text(failureMessage(l10n, failure))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Leaves the password as it was. The router sends someone signed in on
    // to home instead.
    final cancel = TextButton(
      onPressed: _saving ? null : () => context.go('/sign-in'),
      child: Text(l10n.cancel),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.createNewPassword)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: _linkInvalid
            ? [
                Text(l10n.resetLinkInvalid),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => context.go(ForgotPasswordScreen.location),
                  child: Text(l10n.askForNewLink),
                ),
                const SizedBox(height: 8),
                cancel,
              ]
            : [
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: l10n.newPassword,
                    errorText:
                        _localErrors['password'] ??
                        _rejected?.errorFor('password'),
                  ),
                ),
                TextField(
                  controller: _confirmation,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: l10n.confirmNewPassword,
                    errorText: _localErrors['passwordConfirmation'],
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: Text(l10n.saveNewPassword),
                ),
                const SizedBox(height: 8),
                cancel,
              ],
      ),
    );
  }
}
