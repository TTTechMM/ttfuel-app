import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_client.dart';
import '../../api/api_failure.dart';
import '../../l10n/l10n.dart';
import '../../widgets/async_section.dart';
import '../../widgets/failure_view.dart';
import '../options/options_data.dart';
import 'stations_data.dart';

/// Add a fuel pump to a station (`POST /fuel-pumps`), or edit or delete one
/// of its pumps (`PATCH`/`DELETE /fuel-pumps/:id`) when [pumpId] is given.
/// The tank picker offers only this station's fuel tanks.
class FuelPumpScreen extends ConsumerWidget {
  const FuelPumpScreen({super.key, required this.stationId, this.pumpId});

  /// The add route's path under a station.
  static const addPath = 'pumps/new';

  /// The edit route's path under a station.
  static const editPath = 'pumps/:pumpId';

  /// Where the pump [pumpId] of station [stationId] is edited.
  static String editLocation(int stationId, int pumpId) =>
      '/stations/$stationId/pumps/$pumpId';

  final int stationId;
  final int? pumpId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final provider = stationDetailProvider(stationId);
    final pump = switch (ref.watch(provider).value) {
      final station? => _find(station),
      null => null,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(pumpId == null ? l10n.addFuelPump : l10n.editFuelPump),
        actions: [
          if (pump != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.deleteFuelPump,
              onPressed: () => _delete(context, ref, pump.$1),
            ),
        ],
      ),
      body: AsyncSection(
        provider: provider,
        builder: (_, station) => _PumpForm(
          key: ObjectKey(station),
          station: station,
          pump: _find(station),
        ),
      ),
    );
  }

  /// Deletes [pump] once the person confirms.
  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    StationPump pump,
  ) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteFuelPumpQuestion(pump.name)),
        content: Text(l10n.deleteFuelPumpExplained),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(apiClientProvider).delete('/fuel-pumps/${pump.id}');
      invalidateFuelPumps(ref, stationId);
      messenger.showSnackBar(SnackBar(content: Text(l10n.fuelPumpDeleted)));
      router.pop();
    } on ApiFailure catch (failure) {
      messenger.showSnackBar(
        SnackBar(content: Text(failureMessage(l10n, failure))),
      );
    }
  }

  /// The pump being edited and the tank it draws from, or `null` when adding.
  (StationPump, StationTank)? _find(StationDetail station) {
    for (final tank in station.tanks) {
      for (final pump in tank.pumps) {
        if (pump.id == pumpId) return (pump, tank);
      }
    }
    return null;
  }
}

class _PumpForm extends ConsumerStatefulWidget {
  const _PumpForm({super.key, required this.station, required this.pump});

  final StationDetail station;
  final (StationPump, StationTank)? pump;

  @override
  ConsumerState<_PumpForm> createState() => _PumpFormState();
}

class _PumpFormState extends ConsumerState<_PumpForm> {
  late final _name = TextEditingController(text: widget.pump?.$1.name);
  late int? _tankId = widget.pump?.$2.id;
  Rejected? _rejected;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() {
      _busy = true;
      _rejected = null;
    });
    try {
      final api = ref.read(apiClientProvider);
      final body = {'fuelTankId': _tankId, 'name': _name.text};
      final pump = widget.pump?.$1;
      if (pump == null) {
        await api.post('/fuel-pumps', body, decode: (_) {});
      } else {
        await api.patch('/fuel-pumps/${pump.id}', body, decode: (_) {});
      }
      invalidateFuelPumps(ref, widget.station.id);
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
      if (mounted) setState(() => _busy = false);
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
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            isExpanded: true,
            initialValue: _tankId,
            decoration: InputDecoration(
              labelText: l10n.fuelTank,
              errorText: _rejected?.errorFor('fuelTankId'),
            ),
            items: [
              for (final tank in widget.station.tanks)
                DropdownMenuItem(
                  value: tank.id,
                  child: Text(
                    '${tank.stock.name} · '
                    '${l10n.fuelTypeLabel(tank.stock.fuelType)}',
                  ),
                ),
            ],
            onChanged: (id) => setState(() => _tankId = id),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _busy ? null : _save, child: Text(l10n.save)),
        ],
      ),
    );
  }
}

/// Reloads everything that lists a station's fuel pumps, after one is added,
/// changed or deleted.
void invalidateFuelPumps(WidgetRef ref, int stationId) => ref
  ..invalidate(stationDetailProvider(stationId))
  ..invalidate(stationListProvider)
  ..invalidate(fuelPumpOptionsProvider(stationId));
