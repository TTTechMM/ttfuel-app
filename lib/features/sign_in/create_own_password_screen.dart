import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_failure.dart';
import '../../l10n/l10n.dart';
import '../../session/session.dart';
import '../../widgets/failure_view.dart';
import '../account/password_rules.dart';

/// Where an owner replaces their Temporary Password with their own. Until
/// they do, the router keeps them here; saving or signing out leaves it.
class CreateOwnPasswordScreen extends ConsumerStatefulWidget {
  const CreateOwnPasswordScreen({super.key});

  static const location = '/create-password';

  @override
  ConsumerState<CreateOwnPasswordScreen> createState() =>
      _CreateOwnPasswordScreenState();
}

class _CreateOwnPasswordScreenState
    extends ConsumerState<CreateOwnPasswordScreen> {
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  Rejected? _rejected;

  /// Errors found here before sending, keyed like the API's field errors.
  var _localErrors = <String, String>{};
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
      passwordKey: 'newPassword',
      confirmationKey: 'newPasswordConfirmation',
    );
    if (_password.text.isEmpty) {
      localErrors['newPassword'] = l10n.passwordTooShort(passwordMinLength);
    }
    setState(() => _localErrors = localErrors);
    if (localErrors.isNotEmpty) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _saving = true;
      _rejected = null;
    });
    try {
      // The router moves on to Home once the session says it is replaced.
      await ref
          .read(sessionProvider.notifier)
          .createOwnPassword(_password.text);
    } on Rejected catch (rejected) {
      if (mounted) setState(() => _rejected = rejected);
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
    return Scaffold(
      appBar: AppBar(title: Text(l10n.createNewPassword)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.createOwnPasswordExplained),
          const SizedBox(height: 16),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: InputDecoration(
              labelText: l10n.newPassword,
              errorText:
                  _localErrors['newPassword'] ??
                  _rejected?.errorFor('newPassword'),
            ),
          ),
          TextField(
            controller: _confirmation,
            obscureText: true,
            decoration: InputDecoration(
              labelText: l10n.confirmNewPassword,
              errorText: _localErrors['newPasswordConfirmation'],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: Text(l10n.saveNewPassword),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _saving
                ? null
                : () => ref.read(sessionProvider.notifier).signOut(),
            child: Text(l10n.signOut),
          ),
        ],
      ),
    );
  }
}
