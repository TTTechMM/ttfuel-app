import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_client.dart';
import '../../api/api_failure.dart';
import '../../l10n/l10n.dart';
import '../../session/role_rules.dart';
import '../../session/session.dart';
import '../../widgets/chip_multi_select.dart';
import '../../widgets/failure_view.dart';
import '../account/password_rules.dart';
import '../options/options_data.dart';
import 'user.dart';
import 'user_detail_screen.dart';

/// Adds an employee, or for an owner also a manager. Only a manager signs
/// in, so only a manager is asked for an email and a password.
class CreateUserScreen extends StatelessWidget {
  const CreateUserScreen({super.key});

  /// The route's path under Users.
  static const path = 'new';

  @override
  Widget build(BuildContext context) => const _UserForm();
}

/// Changes a user's details. Leaving a manager's password blank keeps it.
class EditUserScreen extends ConsumerWidget {
  const EditUserScreen({super.key, required this.id});

  final int id;

  /// The route's path under a user's detail.
  static const path = 'edit';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(userProvider(id))) {
      AsyncData(:final value) => _UserForm(key: ObjectKey(value), user: value),
      AsyncError(:final error) => Scaffold(
        appBar: AppBar(),
        body: UserLoadFailure(id: id, error: error),
      ),
      _ => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

class _UserForm extends ConsumerStatefulWidget {
  const _UserForm({super.key, this.user});

  /// The user being edited, or null when adding one.
  final ManagedUser? user;

  @override
  ConsumerState<_UserForm> createState() => _UserFormState();
}

class _UserFormState extends ConsumerState<_UserForm> {
  late final _name = TextEditingController(text: widget.user?.name);
  late final _email = TextEditingController(text: widget.user?.email);
  late final _phone = TextEditingController(text: widget.user?.phone);
  late final _address = TextEditingController(text: widget.user?.address);
  final _password = TextEditingController();
  final _passwordConfirmation = TextEditingController();
  late var _role = widget.user?.role ?? UserRole.employee;

  /// The employee's station as chosen here; null until a choice is made.
  late int? _stationId = widget.user?.station?.id;

  /// The manager's stations (Station Access) as chosen here. Kept apart
  /// from the employee's station, so switching roles and back loses neither.
  late var _stationIds = {...?widget.user?.stations.map((s) => s.id)};
  Rejected? _rejected;

  /// Errors found here before sending, keyed like the API's field errors.
  var _localErrors = <String, String>{};
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [
      _name,
      _email,
      _phone,
      _address,
      _password,
      _passwordConfirmation,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _editing => widget.user != null;

  bool get _signsIn => _role == UserRole.manager;

  /// The employee's station: the one chosen, or on create the only station
  /// on offer.
  int? _employeeStationId(List<PickerOption> stations) =>
      _stationId ??
      (!_editing && stations.length == 1 ? stations.single.id : null);

  Future<void> _save() async {
    final l10n = context.l10n;
    final localErrors = _signsIn
        ? newPasswordErrors(
            l10n,
            password: _password.text,
            confirmation: _passwordConfirmation.text,
            passwordKey: 'password',
            confirmationKey: 'passwordConfirmation',
          )
        : <String, String>{};
    setState(() => _localErrors = localErrors);
    if (localErrors.isNotEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    final api = ref.read(apiClientProvider);
    final user = widget.user;
    final stations = ref.read(stationOptionsProvider).value ?? const [];
    setState(() {
      _saving = true;
      _rejected = null;
    });
    final body = {
      'name': _name.text,
      'role': _role.name,
      if (_signsIn) 'email': _email.text,
      'phone': _phone.text,
      'address': _address.text,
      if (_signsIn && (!_editing || _password.text.isNotEmpty))
        'password': _password.text,
      if (_role == UserRole.employee) 'stationId': _employeeStationId(stations),
      if (_role == UserRole.manager) 'stationIds': _stationIds.toList(),
    };
    try {
      if (user == null) {
        await api.post('/users', body, decode: ManagedUser.fromJson);
      } else {
        await api.patch(
          '/users/${user.id}',
          body,
          decode: ManagedUser.fromJson,
        );
        ref.invalidate(userProvider(user.id));
      }
      usersChanged(ref);
      messenger.showSnackBar(
        SnackBar(content: Text(_editing ? l10n.saved : l10n.userAdded)),
      );
      if (mounted) context.pop();
    } on Rejected catch (rejected) {
      if (mounted) setState(() => _rejected = rejected);
      if (rejected.errors.isEmpty) {
        messenger.showSnackBar(
          SnackBar(content: Text(failureMessage(l10n, rejected))),
        );
      }
    } on NotFound {
      messenger.showSnackBar(SnackBar(content: Text(l10n.userNotFound)));
      if (user != null) ref.invalidate(userProvider(user.id));
      if (mounted) context.pop();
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
          errorText: _localErrors[key] ?? _rejected?.errorFor(key),
        );
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? l10n.editUser : l10n.addUser)),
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
          if (_role == UserRole.employee) ...[
            _stationPicker(),
            const SizedBox(height: 8),
          ],
          if (_role == UserRole.manager) ...[
            const SizedBox(height: 16),
            _stationsPicker(),
          ],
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
          if (_signsIn) ...[
            TextField(
              controller: _password,
              obscureText: true,
              decoration: field(
                l10n.password,
                'password',
                hint: _editing ? l10n.passwordKeepHint : null,
              ),
            ),
            TextField(
              controller: _passwordConfirmation,
              obscureText: true,
              decoration: field(l10n.confirmPassword, 'passwordConfirmation'),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  /// The manager's Station Access, from the company's stations.
  Widget _stationsPicker() {
    final options = ref.watch(stationOptionsProvider);
    return RetryablePicker(
      options: options,
      onRetry: () => ref.invalidate(stationOptionsProvider),
      picker: ChipMultiSelect(
        label: context.l10n.stations,
        options: options.value ?? const [],
        selected: _stationIds,
        errorText: _rejected?.errorFor('stationIds'),
        onChanged: (ids) => setState(() => _stationIds = ids),
      ),
    );
  }

  /// The employee's station, from the stations this person can reach.
  Widget _stationPicker() {
    final options = ref.watch(stationOptionsProvider);
    final stations = options.value ?? const [];
    return RetryablePicker(
      options: options,
      onRetry: () => ref.invalidate(stationOptionsProvider),
      picker: DropdownButtonFormField<int>(
        // Starts afresh once the stations arrive, so a pre-fill shows.
        key: ValueKey(('station', options.hasValue)),
        isExpanded: true,
        initialValue: _employeeStationId(stations),
        decoration: InputDecoration(
          labelText: context.l10n.station,
          errorText: _rejected?.errorFor('stationId'),
        ),
        items: [
          for (final station in stations)
            DropdownMenuItem(value: station.id, child: Text(station.name)),
        ],
        onChanged: (id) => setState(() => _stationId = id),
      ),
    );
  }
}
