import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../formatting.dart';
import '../../l10n/l10n.dart';
import '../../session/role_rules.dart';
import '../../session/session.dart';
import '../../widgets/async_section.dart';
import '../home/home_filter.dart';
import 'profit_data.dart';

/// The signed-in role; a manager's view until the session says otherwise,
/// so no profit figure is ever shown by mistake.
Role _role(WidgetRef ref) =>
    ref.watch(sessionProvider).value?.role ?? Role.manager;

/// The card's and screen's title: "Profit and Loss" for a role that can see
/// profit, "Revenue & Expenses" for one that can't.
String _title(BuildContext context, WidgetRef ref) => _role(ref).canSeeProfit
    ? context.l10n.profitAndLoss
    : context.l10n.revenueAndExpenses;

/// Home's Profit card: the summary for Home's period and station. Tapping
/// it opens the [ProfitScreen].
class ProfitCard extends ConsumerWidget {
  const ProfitCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncSection(
      provider: profitSummaryProvider,
      builder: (context, summary) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go('/home/${ProfitScreen.path}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                ListTile(
                  title: Text(
                    _title(context, ref),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                ),
                _ProfitFigures(summary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Profit by station, then by fuel type, for Home's period and station. A
/// role that can't see profit gets Revenue and Station expenses only.
class ProfitScreen extends ConsumerWidget {
  const ProfitScreen({super.key});

  /// The route's path under the Home tab.
  static const path = 'profit';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final filter = ref.watch(homeFilterProvider);
    // One station's breakdown by station is just that station: hide it.
    final byStation = filter.stationId == null;
    final canSeeProfit = _role(ref).canSeeProfit;
    final heading = Theme.of(context).textTheme.titleLarge;
    return Scaffold(
      appBar: AppBar(title: Text(_title(context, ref))),
      body: PullToRefresh(
        providers: [
          if (byStation) profitByStationProvider,
          profitByFuelTypeProvider,
        ],
        // Not a lazy ListView, as on Home: a section scrolled out of sight
        // would drop its data and load it again.
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${formatDay(filter.start)} – ${formatDay(filter.end)}'),
              if (byStation) ...[
                const SizedBox(height: 16),
                Text(l10n.byStation, style: heading),
                AsyncSection(
                  provider: profitByStationProvider,
                  builder: (context, rows) => rows.isEmpty
                      ? const _Empty()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final row in rows)
                              _Row(
                                row.stationName,
                                _ProfitFigures(row.figures),
                              ),
                          ],
                        ),
                ),
              ],
              const SizedBox(height: 16),
              Text(l10n.byFuelType, style: heading),
              AsyncSection(
                provider: profitByFuelTypeProvider,
                builder: (context, rows) => rows.isEmpty
                    ? const _Empty()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final row in rows)
                            _Row(
                              row.fuelType == null
                                  ? l10n.deletedFuelTank
                                  : l10n.fuelTypeLabel(row.fuelType!),
                              Column(
                                children: [
                                  _Figure(l10n.revenue, row.revenue),
                                  if (canSeeProfit) ...[
                                    _Figure(
                                      l10n.costOfFuelSold,
                                      row.costOfFuelSold,
                                    ),
                                    _Figure(l10n.grossProfit, row.grossProfit),
                                  ],
                                ],
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The figures a role sees: Cost of Fuel Sold, Gross Profit and Net Profit
/// for the owner only, and a manager's expenses labelled as station
/// expenses.
class _ProfitFigures extends ConsumerWidget {
  const _ProfitFigures(this.figures);

  final ProfitFigures figures;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final role = _role(ref);
    return Column(
      children: [
        _Figure(l10n.revenue, figures.revenue),
        if (role.canSeeProfit) ...[
          _Figure(l10n.costOfFuelSold, figures.costOfFuelSold),
          _Figure(l10n.grossProfit, figures.grossProfit),
        ],
        _Figure(
          role.seesCompanyLevelExpenses ? l10n.expenses : l10n.stationExpenses,
          figures.expenses,
        ),
        if (role.canSeeProfit) ...[
          const Divider(),
          _Figure(l10n.netProfit, figures.netProfit),
        ],
      ],
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.amount);

  final String label;

  /// `null` when the API didn't send it: shown as a dash, never worked out.
  final Decimal? amount;

  @override
  Widget build(BuildContext context) {
    final amount = this.amount;
    return ListTile(
      dense: true,
      title: Text(label),
      trailing: Text(
        amount == null ? '–' : formatMoney(amount),
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
  }
}

/// A breakdown row: its name, then its figures.
class _Row extends StatelessWidget {
  const _Row(this.title, this.figures);

  final String title;
  final Widget figures;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            figures,
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Text(context.l10n.nothingInPeriod, textAlign: TextAlign.center),
  );
}
