import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_client.dart';
import '../../api/api_failure.dart';
import '../../l10n/l10n.dart';
import '../../session/role_rules.dart';
import '../../session/session.dart';
import '../../widgets/failure_view.dart';
import 'user.dart';

/// Adds an employee, or for an owner also a manager. Only a manager signs
/// in, so only a manager is asked for an email and a password.
class CreateUserScreen extends ConsumerStatefulWidget {
  const CreateUserScreen({super.key});

  /// The route's path under Users.
  static const path = 'new';

  @override
  ConsumerState<CreateUserScreen> createState() => _CreateUserScreenState();
}

class _CreateUserScreenState extends ConsumerState<CreateUserScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _password = TextEditingController();
  var _role = UserRole.employee;
  Rejected? _rejected;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _address, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _signsIn => _role == UserRole.manager;

  Future<void> _save() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _saving = true;
      _rejected = null;
    });
    try {
      await ref.read(apiClientProvider).post('/users', {
        'name': _name.text,
        'role': _role.name,
        if (_signsIn) 'email': _email.text,
        'phone': _phone.text,
        'address': _address.text,
        if (_signsIn) 'password': _password.text,
      }, decode: ManagedUser.fromJson);
      ref.invalidate(usersListProvider);
      messenger.showSnackBar(SnackBar(content: Text(l10n.userAdded)));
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
    final roles =
        ref.watch(sessionProvider).value?.role.manageableRoles ??
        const [UserRole.employee];
    InputDecoration field(String label, String key, {String? hint}) =>
        InputDecoration(
          labelText: label,
          hintText: hint,
          errorText: _rejected?.errorFor(key),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.addUser)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (roles.length > 1) ...[
            Text(l10n.role, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<UserRole>(
              segments: [
                for (final role in roles)
                  ButtonSegment(
                    value: role,
                    label: Text(l10n.userRoleLabel(role)),
                  ),
              ],
              selected: {_role},
              onSelectionChanged: (s) => setState(() => _role = s.single),
            ),
            if (_rejected?.errorFor('role') case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 8),
          ],
          TextField(controller: _name, decoration: field(l10n.name, 'name')),
          if (_signsIn)
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: field(l10n.email, 'email'),
            ),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: field(l10n.phone, 'phone', hint: l10n.phoneHint),
          ),
          TextField(
            controller: _address,
            decoration: field(l10n.address, 'address'),
          ),
          if (_signsIn)
            TextField(
              controller: _password,
              obscureText: true,
              decoration: field(l10n.password, 'password'),
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}
