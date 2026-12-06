import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../formatting.dart';
import '../../l10n/l10n.dart';
import '../../session/role_rules.dart';
import '../../session/session.dart';
import '../../widgets/async_section.dart';
import '../../widgets/tank_bar.dart';
import 'fuel_pump_screen.dart';
import 'fuel_tank_actions.dart';
import 'station_actions.dart';
import 'station_edit_screen.dart';
import 'stations_data.dart';

/// One station: its phone and address, its managers (read-only), its fuel
/// tanks (stock, capacity and, for an owner, Current Cost) and its fuel pumps with the tank
/// each draws from.
class StationDetailScreen extends ConsumerWidget {
  const StationDetailScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final provider = stationDetailProvider(id);
    final station = ref.watch(provider).value;
    final name = station?.name;
    return Scaffold(
      appBar: AppBar(
        title: Text(name ?? l10n.station),
        actions: [
          if (name != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: l10n.editStation,
              onPressed: () =>
                  context.go('/stations/$id/${StationEditScreen.path}'),
            ),
          if (station != null) StationMenu(station: station),
        ],
      ),
      body: PullToRefresh(
        providers: [provider],
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            AsyncSection(
              provider: provider,
              builder: (_, station) => _Detail(station),
            ),
          ],
        ),
      ),
    );
  }
}

class _Detail extends ConsumerWidget {
  const _Detail(this.station);

  final StationDetail station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final canSeeProfit =
        ref.watch(sessionProvider).value?.role.canSeeProfit ?? false;
    final titleStyle = Theme.of(context).textTheme.titleLarge;
    final pumps = [
      for (final tank in station.tanks)
        for (final pump in tank.pumps) (pump, tank.stock.name),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.phone_outlined),
                title: Text(l10n.phone),
                subtitle: Text(station.phone ?? '–'),
              ),
              ListTile(
                leading: const Icon(Icons.place_outlined),
                title: Text(l10n.address),
                subtitle: Text(station.address ?? '–'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(l10n.managers, style: titleStyle),
        if (station.managers.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(l10n.noManagers),
          ),
        for (final manager in station.managers)
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(manager.name),
          ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: Text(l10n.fuelTanks, style: titleStyle)),
            AddFuelTankButton(stationId: station.id),
          ],
        ),
        if (station.tanks.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(l10n.noFuelTanks),
          ),
        for (final tank in station.tanks)
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TankBar(tank.stock),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      FuelTankMenu(station: station, tank: tank),
                      if (canSeeProfit && tank.currentCost != null)
                        Expanded(
                          child: Text(
                            l10n.currentCostOf(formatMoney(tank.currentCost!)),
                            textAlign: TextAlign.end,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(child: Text(l10n.fuelPumps, style: titleStyle)),
            if (station.tanks.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.add),
                tooltip: l10n.addFuelPump,
                onPressed: () => context.go(
                  '/stations/${station.id}/${FuelPumpScreen.addPath}',
                ),
              ),
          ],
        ),
        if (pumps.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(l10n.noFuelPumps),
          ),
        for (final (pump, tank) in pumps)
          ListTile(
            leading: const Icon(Icons.ev_station_outlined),
            title: Text(pump.name),
            subtitle: Text(tank),
            trailing: const Icon(Icons.chevron_right),
            onTap: () =>
                context.go(FuelPumpScreen.editLocation(station.id, pump.id)),
          ),
      ],
    );
  }
}
