import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_failure.dart';
import '../../l10n/l10n.dart';
import '../../session/session.dart';
import '../../widgets/failure_view.dart';
import 'password_rules.dart';

/// Changes the signed-in person's password. This phone stays signed in;
/// every other device is signed out.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  /// The route's path under the More tab.
  static const path = 'password';

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _nextConfirmation = TextEditingController();
  Rejected? _rejected;

  /// Errors found here before sending, keyed like the API's field errors.
  var _localErrors = <String, String>{};
  bool _saving = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _nextConfirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    final localErrors = newPasswordErrors(
      l10n,
      password: _next.text,
      confirmation: _nextConfirmation.text,
      passwordKey: 'newPassword',
      confirmationKey: 'newPasswordConfirmation',
    );
    setState(() => _localErrors = localErrors);
    if (localErrors.isNotEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _saving = true;
      _rejected = null;
    });
    try {
      await ref
          .read(sessionProvider.notifier)
          .changePassword(_current.text, _next.text);
      messenger.showSnackBar(SnackBar(content: Text(l10n.passwordChanged)));
      if (mounted) context.pop();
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
      appBar: AppBar(title: Text(l10n.changePassword)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _current,
            obscureText: true,
            decoration: InputDecoration(
              labelText: l10n.currentPassword,
              errorText: _rejected?.errorFor('currentPassword'),
            ),
          ),
          TextField(
            controller: _next,
            obscureText: true,
            decoration: InputDecoration(
              labelText: l10n.newPassword,
              errorText:
                  _localErrors['newPassword'] ??
                  _rejected?.errorFor('newPassword'),
            ),
          ),
          TextField(
            controller: _nextConfirmation,
            obscureText: true,
            decoration: InputDecoration(
              labelText: l10n.confirmNewPassword,
              errorText: _localErrors['newPasswordConfirmation'],
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: Text(l10n.changePassword),
          ),
        ],
      ),
    );
  }
}
