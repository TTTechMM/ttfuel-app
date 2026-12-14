import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../clock.dart';
import '../../formatting.dart';
import '../../l10n/l10n.dart';
import '../../session/role_rules.dart';
import '../../transaction_type.dart';
import '../../widgets/async_section.dart';
import '../../widgets/tank_bar.dart';
import '../../widgets/transaction_type_avatar.dart';
import '../options/options_data.dart';
import '../profit/profit_data.dart';
import '../profit/profit_screen.dart';
import 'home_data.dart';
import 'home_filter.dart';

/// Everything Home shows. Home stays loaded behind the other tabs, so these
/// reload on a pull and on each return to the app.
final homeProviders = <FutureProvider<Object?>>[
  transactionSummaryProvider,
  profitSummaryProvider,
  stockProvider,
  stationOptionsProvider,
];

/// Home: transaction totals for a period and station, then every fuel
/// tank's stock and, for an owner, its Current Cost.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.tabHome)),
      body: PullToRefresh(
        providers: homeProviders,
        // Not a lazy ListView: a section scrolled out of sight would drop
        // its data and load it again on the way back.
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _FilterBar(),
              const SizedBox(height: 8),
              AsyncSection(
                provider: transactionSummaryProvider,
                builder: (_, summary) => _Totals(summary),
              ),
              const SizedBox(height: 8),
              const ProfitCard(),
              const SizedBox(height: 24),
              Text(
                context.l10n.fuelTankStock,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              AsyncSection(
                provider: stockProvider,
                builder: (_, stations) => _Stock(stations),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterBar extends ConsumerWidget {
  const _FilterBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final filter = ref.watch(homeFilterProvider);
    final stations = ref.watch(stationOptionsProvider).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.date_range),
          label: Text('${formatDay(filter.start)} – ${formatDay(filter.end)}'),
          onPressed: () => _pickPeriod(context, ref, filter),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<int?>(
          isExpanded: true,
          initialValue: filter.stationId,
          decoration: InputDecoration(
            labelText: l10n.station,
            border: const OutlineInputBorder(),
          ),
          items: [
            DropdownMenuItem(child: Text(l10n.allStations)),
            for (final station in stations)
              DropdownMenuItem(value: station.id, child: Text(station.name)),
          ],
          onChanged: ref.read(homeFilterProvider.notifier).setStation,
        ),
      ],
    );
  }

  Future<void> _pickPeriod(
    BuildContext context,
    WidgetRef ref,
    HomeFilter filter,
  ) async {
    final today = yangonDate(ref.read(clockProvider)());
    final picked = await showDateRangePicker(
      context: context,
      helpText: context.l10n.period,
      firstDate: DateTime(2000),
      lastDate: DateTime(today.year, today.month, today.day),
      initialDateRange: DateTimeRange(
        start: DateTime(
          filter.start.year,
          filter.start.month,
          filter.start.day,
        ),
        end: DateTime(filter.end.year, filter.end.month, filter.end.day),
      ),
    );
    if (picked == null) return;
    ref.read(homeFilterProvider.notifier).setPeriod(picked.start, picked.end);
  }
}

class _Totals extends StatelessWidget {
  const _Totals(this.summary);

  final TransactionSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            _Figure(
              TransactionType.buy,
              l10n.buyAmount,
              formatMoney(summary.buyAmount),
            ),
            _Figure(
              TransactionType.sell,
              l10n.sellAmount,
              formatMoney(summary.sellAmount),
            ),
            _Figure(
              TransactionType.expense,
              l10n.expenseAmount,
              formatMoney(summary.expenseAmount),
            ),
            const Divider(),
            _Figure(
              TransactionType.buy,
              l10n.litersBought,
              formatLiters(summary.buyLiter),
            ),
            _Figure(
              TransactionType.sell,
              l10n.litersSold,
              formatLiters(summary.sellLiter),
            ),
          ],
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.type, this.label, this.value);

  final TransactionType type;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: TransactionTypeAvatar(type),
      title: Text(label),
      trailing: Text(value, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

class _Stock extends ConsumerWidget {
  const _Stock(this.stations);

  final List<StationStock> stations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canSeeProfit = signedInRole(ref).canSeeProfit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final station in stations)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    station.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (station.tanks.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(context.l10n.noFuelTanks),
                    ),
                  for (final tank in station.tanks) ...[
                    TankBar(tank),
                    if (canSeeProfit)
                      Text(
                        context.l10n.currentCostOf(
                          formatOptionalMoney(tank.currentCost),
                        ),
                        textAlign: TextAlign.end,
                      ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
