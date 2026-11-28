import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_client.dart';
import '../../api/api_failure.dart';
import '../../l10n/l10n.dart';
import '../../session/role_rules.dart';
import '../../session/session.dart';
import '../../widgets/failure_view.dart';
import '../home/home_filter.dart';
import '../home/home_screen.dart';
import '../transactions/transaction_filter.dart';
import 'stations_data.dart';

/// Station detail's app-bar menu with "Delete station", for an owner only.
///
/// The menu shows even while the station lists fuel tanks: a refused delete
/// shows the API's reason, and the API stays the judge, since a tank can be
/// added or deleted in the admin panel meanwhile.
/// Whether the signed-in person may add and delete stations.
bool canManageStations(WidgetRef ref) =>
    ref.watch(sessionProvider).value?.role.canManageStations ?? false;

class StationMenu extends ConsumerWidget {
  const StationMenu({super.key, required this.station});

  final StationDetail station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!canManageStations(ref)) return const SizedBox.shrink();
    final l10n = context.l10n;
    return PopupMenuButton<VoidCallback>(
      tooltip: l10n.stationActions,
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: () => _delete(context, ref),
          child: Text(l10n.deleteStation),
        ),
      ],
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteStation),
        content: Text(l10n.deleteStationConfirm(station.name)),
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
    if (confirmed != true || !context.mounted) return;
    String done;
    try {
      await ref.read(apiClientProvider).delete('/stations/${station.id}');
      done = l10n.stationDeleted;
    } on NotFound {
      // Deleted elsewhere meanwhile: gone all the same, so leave its detail.
      done = l10n.stationNotFound;
    } on Rejected catch (rejected) {
      // The server's reason (it still has fuel tanks), word for word.
      final reason =
          rejected.errorFor('station') ??
          rejected.errors.values.firstOrNull?.firstOrNull ??
          failureMessage(l10n, rejected);
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.cantDeleteStation),
          content: Text(reason),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.ok),
            ),
          ],
        ),
      );
      return;
    } on ApiFailure catch (failure) {
      messenger.showSnackBar(
        SnackBar(content: Text(failureMessage(l10n, failure))),
      );
      return;
    }
    _gone(ref);
    messenger.showSnackBar(SnackBar(content: Text(done)));
    router.go('/stations');
  }

  /// After the station is gone: reloads the station list and Home (with
  /// the station pickers' list), and drops it from Home's and Transactions' filters,
  /// whose pickers no longer offer it. Its detail isn't reloaded: the
  /// screen is being left, and it would only answer `404`.
  void _gone(WidgetRef ref) {
    final id = station.id;
    ref.invalidate(stationListProvider);
    // Home's providers include the station pickers' list.
    for (final provider in homeProviders) {
      ref.invalidate(provider);
    }
    ref.read(homeFilterProvider.notifier).forgetStation(id);
    ref.read(transactionFilterProvider.notifier).forgetStation(id);
  }
}
