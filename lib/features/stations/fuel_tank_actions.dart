import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_client.dart';
import '../../api/api_failure.dart';
import '../../l10n/l10n.dart';
import '../../session/role_rules.dart';
import '../../session/session.dart';
import '../../widgets/failure_view.dart';
import 'fuel_tank_form_screen.dart';
import 'fuel_transfer.dart';
import 'fuel_tanks_data.dart';
import 'stations_data.dart';

/// Whether the signed-in person may add, edit and delete fuel tanks.
bool _canManageFuelTanks(WidgetRef ref) =>
    ref.watch(sessionProvider).value?.role.canManageFuelTanks ?? false;

/// Station detail's "Add fuel tank", for an owner only.
class AddFuelTankButton extends ConsumerWidget {
  const AddFuelTankButton({super.key, required this.stationId});

  final int stationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_canManageFuelTanks(ref)) return const SizedBox.shrink();
    return IconButton(
      icon: const Icon(Icons.add),
      tooltip: context.l10n.addFuelTank,
      onPressed: () =>
          context.go('/stations/$stationId/${FuelTankFormScreen.addPath}'),
    );
  }
}

/// A fuel tank's Edit, Delete and Transfer fuel menu on station detail, for
/// an owner only.
class FuelTankMenu extends ConsumerWidget {
  const FuelTankMenu({super.key, required this.station, required this.tank});

  final StationDetail station;
  final StationTank tank;

  int get stationId => station.id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_canManageFuelTanks(ref)) return const SizedBox.shrink();
    final l10n = context.l10n;
    return PopupMenuButton<VoidCallback>(
      tooltip: l10n.fuelTankActions,
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: () => context.go(
            '/stations/$stationId/${FuelTankFormScreen.editPathFor(tank.id)}',
          ),
          child: Text(l10n.edit),
        ),
        PopupMenuItem(
          value: () => _delete(context, ref),
          child: Text(l10n.delete),
        ),
        if (canTransferFuel(ref, station, tank))
          PopupMenuItem(
            value: () => transferFuel(context, ref, station, tank),
            child: Text(l10n.transferFuel),
          ),
      ],
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteFuelTank),
        content: Text(l10n.deleteFuelTankConfirm(tank.stock.name)),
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
      await ref.read(apiClientProvider).delete('/fuel-tanks/${tank.id}');
      fuelTanksChanged(ref, stationId);
      messenger.showSnackBar(SnackBar(content: Text(l10n.fuelTankDeleted)));
    } on Rejected catch (rejected) {
      // The server's reason (it still holds fuel), word for word.
      final reason =
          rejected.errorFor('fuel_tank') ??
          rejected.errors.values.firstOrNull?.firstOrNull ??
          failureMessage(l10n, rejected);
      if (!context.mounted) return;
      final offerTransfer = canTransferFuel(ref, station, tank);
      final transfer = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.cantDeleteFuelTank),
          content: Text(reason),
          actions: [
            if (offerTransfer)
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.transferFuel),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.ok),
            ),
          ],
        ),
      );
      // The owner deletes again after the transfer: the API has no combined
      // call.
      if (transfer == true && context.mounted) {
        await transferFuel(context, ref, station, tank);
      }
    } on ApiFailure catch (failure) {
      messenger.showSnackBar(
        SnackBar(content: Text(failureMessage(l10n, failure))),
      );
    }
  }
}
