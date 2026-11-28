import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../api/api_failure.dart';
import '../../formatting.dart';
import '../../l10n/l10n.dart';
import '../../session/role_rules.dart';
import '../../session/session.dart';
import '../../widgets/failure_view.dart';
import 'fuel_tanks_data.dart';
import 'stations_data.dart';

/// The tanks [source]'s fuel could go to: the other tanks of [station] that
/// take the same fuel type, from the station detail already loaded.
List<StationTank> transferTargets(
  StationDetail station,
  StationTank source,
) => [
  for (final tank in station.tanks)
    if (tank.id != source.id && tank.stock.fuelType == source.stock.fuelType)
      tank,
];

/// Whether the signed-in person is offered a Fuel Transfer out of [source]:
/// an owner, a tank holding fuel, and a same-type tank beside it.
bool canTransferFuel(
  WidgetRef ref,
  StationDetail station,
  StationTank source,
) =>
    (ref.watch(sessionProvider).value?.role.canTransferFuel ?? false) &&
    source.stock.currentAmount > Decimal.zero &&
    transferTargets(station, source).isNotEmpty;

/// Opens the target picker for a Fuel Transfer out of [source]. After a
/// transfer, station detail and Home's stock reload.
Future<void> transferFuel(
  BuildContext context,
  WidgetRef ref,
  StationDetail station,
  StationTank source,
) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final transferred = await showDialog<bool>(
    context: context,
    builder: (_) => _TransferDialog(
      source: source,
      targets: transferTargets(station, source),
    ),
  );
  if (transferred != true) return;
  fuelTanksChanged(ref, station.id);
  messenger.showSnackBar(SnackBar(content: Text(l10n.fuelTransferred)));
}

Decimal _freeSpace(StationTank tank) =>
    tank.stock.capacity - tank.stock.currentAmount;

class _TransferDialog extends ConsumerStatefulWidget {
  const _TransferDialog({required this.source, required this.targets});

  final StationTank source;
  final List<StationTank> targets;

  @override
  ConsumerState<_TransferDialog> createState() => _TransferDialogState();
}

class _TransferDialogState extends ConsumerState<_TransferDialog> {
  String? _error;
  bool _sending = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final source = widget.source.stock;
    return AlertDialog(
      title: Text(l10n.transferFuel),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${source.name} · ${formatLiters(source.currentAmount)}'),
            const SizedBox(height: 8),
            for (final target in widget.targets) _targetTile(target),
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }

  Widget _targetTile(StationTank target) {
    final l10n = context.l10n;
    final free = _freeSpace(target);
    final hasRoom = free >= widget.source.stock.currentAmount;
    final freeText = l10n.freeSpaceOf(
      formatLiters(free < Decimal.zero ? Decimal.zero : free),
    );
    return ListTile(
      contentPadding: EdgeInsets.zero,
      enabled: hasRoom && !_sending,
      title: Text(target.stock.name),
      subtitle: Text(hasRoom ? freeText : '$freeText · ${l10n.notEnoughSpace}'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _transferTo(target),
    );
  }

  Future<void> _transferTo(StationTank target) async {
    final l10n = context.l10n;
    final source = widget.source.stock;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.transferFuel),
        content: Text(
          l10n.transferFuelConfirm(
            formatLiters(source.currentAmount),
            source.name,
            target.stock.name,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.transfer),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(apiClientProvider).post(
        '/fuel-tanks/${widget.source.id}/transfer',
        {'targetFuelTankId': target.id},
        decode: (_) {},
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = switch (failure) {
          Rejected() =>
            failure.errorFor('targetFuelTankId') ??
                failure.errors.values.firstOrNull?.firstOrNull ??
                failureMessage(l10n, failure),
          _ => failureMessage(l10n, failure),
        };
      });
    }
  }
}
