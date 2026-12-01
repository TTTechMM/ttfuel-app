import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../api/api_failure.dart';
import '../../l10n/l10n.dart';
import '../../session/role_rules.dart';
import '../../session/session.dart';
import '../../widgets/failure_view.dart';
import '../options/options_data.dart';

/// The editable part of `GET /auth/me`, plus a manager's Station Access.
class Profile {
  const Profile({
    required this.user,
    this.phone,
    this.address,
    this.stations = const [],
  });

  factory Profile.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return Profile(
      user: CurrentUser.fromJson(map),
      phone: map['phone'] as String?,
      address: map['address'] as String?,
      stations: [
        for (final station in (map['stations'] as List<Object?>?) ?? const [])
          PickerOption.fromJson(station),
      ],
    );
  }

  final CurrentUser user;
  final String? phone;
  final String? address;

  /// The stations a manager runs; empty for an owner.
  final List<PickerOption> stations;
}

/// Loaded fresh each time the screen opens (ADR-0001).
final profileProvider = FutureProvider.autoDispose<Profile>(
  (ref) =>
      ref.read(apiClientProvider).get('/auth/me', decode: Profile.fromJson),
);

/// The signed-in person's own name, phone and address.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  /// The route's path under the More tab.
  static const path = 'profile';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.profile)),
      body: switch (profile) {
        AsyncData(:final value) => RefreshIndicator(
          onRefresh: () => ref.refresh(profileProvider.future),
          child: _ProfileForm(key: ObjectKey(value), profile: value),
        ),
        AsyncError(:final error) => FailureView(
          error: error,
          onRetry: () => ref.invalidate(profileProvider),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({super.key, required this.profile});

  final Profile profile;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  late final _name = TextEditingController(text: widget.profile.user.name);
  late final _phone = TextEditingController(text: widget.profile.phone);
  late final _address = TextEditingController(text: widget.profile.address);
  Rejected? _rejected;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _saving = true;
      _rejected = null;
    });
    try {
      final saved = await ref.read(apiClientProvider).patch('/auth/me', {
        'name': _name.text,
        'phone': _phone.text,
        'address': _address.text,
      }, decode: Profile.fromJson);
      ref.read(sessionProvider.notifier).profileChanged(saved.user);
      messenger.showSnackBar(SnackBar(content: Text(l10n.saved)));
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
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _name,
          decoration: InputDecoration(
            labelText: l10n.name,
            errorText: _rejected?.errorFor('name'),
          ),
        ),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: l10n.phone,
            hintText: l10n.phoneHint,
            errorText: _rejected?.errorFor('phone'),
          ),
        ),
        TextField(
          controller: _address,
          decoration: InputDecoration(
            labelText: l10n.address,
            errorText: _rejected?.errorFor('address'),
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.save)),
        if (widget.profile.user.role.hasStationAccess)
          _YourStations(stations: widget.profile.stations),
      ],
    );
  }
}

/// A manager's Station Access, read-only. "No stations" is a fallback for bad
/// data: a manager always runs at least one station.
class _YourStations extends StatelessWidget {
  const _YourStations({required this.stations});

  final List<PickerOption> stations;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 32),
        Text(l10n.yourStations, style: Theme.of(context).textTheme.titleMedium),
        if (stations.isEmpty)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.noStations),
          )
        else
          for (final station in stations)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(station.name),
            ),
      ],
    );
  }
}
