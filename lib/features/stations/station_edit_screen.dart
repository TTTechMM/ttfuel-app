import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_client.dart';
import '../../api/api_failure.dart';
import '../../l10n/l10n.dart';
import '../../widgets/async_section.dart';
import '../../widgets/failure_view.dart';
import 'stations_data.dart';

/// Add a station (`POST /stations`, owner only) or edit one's name, phone
/// and address (`PATCH /stations/:id`). Both send the same fields.
class StationEditScreen extends StatelessWidget {
  const StationEditScreen({super.key, required int this.id});

  /// A new station, at [addPath].
  const StationEditScreen.add({super.key}) : id = null;

  /// The route's path under a station.
  static const path = 'edit';

  /// The route's path under the Stations tab.
  static const addPath = 'new';

  /// The station to edit; `null` adds one.
  final int? id;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final id = this.id;
    if (id == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.addStation)),
        body: const _StationForm(station: null),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.editStation)),
      body: AsyncSection(
        provider: stationDetailProvider(id),
        builder: (_, station) =>
            _StationForm(key: ObjectKey(station), station: station),
      ),
    );
  }
}

class _StationForm extends ConsumerStatefulWidget {
  const _StationForm({super.key, required this.station});

  /// `null` for a new station.
  final StationDetail? station;

  @override
  ConsumerState<_StationForm> createState() => _StationFormState();
}

class _StationFormState extends ConsumerState<_StationForm> {
  late final _name = TextEditingController(text: widget.station?.name);
  late final _phone = TextEditingController(text: widget.station?.phone);
  late final _address = TextEditingController(text: widget.station?.address);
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
    final router = GoRouter.of(context);
    final api = ref.read(apiClientProvider);
    final body = {
      'name': _name.text,
      'phone': _phone.text,
      'address': _address.text,
    };
    setState(() {
      _saving = true;
      _rejected = null;
    });
    try {
      if (widget.station case final station?) {
        await api.patch('/stations/${station.id}', body, decode: (_) {});
        stationsChanged(ref, station.id);
        messenger.showSnackBar(SnackBar(content: Text(l10n.saved)));
        router.pop();
      } else {
        // No companyId: the API takes it from the signed-in owner.
        final added = await api.post(
          '/stations',
          body,
          decode: StationDetail.fromJson,
        );
        stationsChanged(ref, added.id);
        messenger.showSnackBar(SnackBar(content: Text(l10n.stationAdded)));
        // On to its detail, where the owner adds its fuel tanks.
        router.go('/stations/${added.id}');
      }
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
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}
