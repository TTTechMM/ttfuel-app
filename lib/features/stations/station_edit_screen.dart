import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_client.dart';
import '../../api/api_failure.dart';
import '../../l10n/l10n.dart';
import '../../widgets/async_section.dart';
import '../../widgets/failure_view.dart';
import '../home/home_data.dart';
import '../options/options_data.dart';
import 'stations_data.dart';

/// Edit a station's name, phone and address (`PATCH /stations/:id`).
class StationEditScreen extends StatelessWidget {
  const StationEditScreen({super.key, required this.id});

  /// The route's path under a station.
  static const path = 'edit';

  final int id;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.editStation)),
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

  final StationDetail station;

  @override
  ConsumerState<_StationForm> createState() => _StationFormState();
}

class _StationFormState extends ConsumerState<_StationForm> {
  late final _name = TextEditingController(text: widget.station.name);
  late final _phone = TextEditingController(text: widget.station.phone);
  late final _address = TextEditingController(text: widget.station.address);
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
    final id = widget.station.id;
    setState(() {
      _saving = true;
      _rejected = null;
    });
    try {
      await ref.read(apiClientProvider).patch('/stations/$id', {
        'name': _name.text,
        'phone': _phone.text,
        'address': _address.text,
      }, decode: (_) {});
      // Everywhere the station's name or details show reloads.
      ref
        ..invalidate(stationDetailProvider(id))
        ..invalidate(stationListProvider)
        ..invalidate(stockProvider)
        ..invalidate(stationOptionsProvider);
      messenger.showSnackBar(SnackBar(content: Text(l10n.saved)));
      router.pop();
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
