import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../formatting.dart';
import '../../fuel_type.dart';
import '../home/home_filter.dart';

/// Revenue, Cost of Fuel Sold, Gross Profit and Expenses for a period, as
/// `/profit/summary` and each `/profit/by-station` row send them.
class ProfitFigures {
  const ProfitFigures({
    required this.revenue,
    required this.costOfFuelSold,
    required this.grossProfit,
    required this.expenses,
    this.netProfit,
  });

  factory ProfitFigures.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    Decimal field(String key) => parseDecimal(map[key] as String);
    final net = map['netProfit'] as String?;
    return ProfitFigures(
      revenue: field('revenue'),
      costOfFuelSold: field('costOfFuelSold'),
      grossProfit: field('grossProfit'),
      expenses: field('expenses'),
      netProfit: net == null ? null : parseDecimal(net),
    );
  }

  final Decimal revenue;
  final Decimal costOfFuelSold;
  final Decimal grossProfit;
  final Decimal expenses;

  /// As the API sent it; `null` when left out. Whether Net Profit is shown
  /// is for the role rules to say, so screens read [net] instead.
  final Decimal? netProfit;

  /// Gross Profit minus Expenses.
  Decimal get net => netProfit ?? grossProfit - expenses;
}

/// One `/profit/by-station` row.
class StationProfit {
  const StationProfit({required this.stationName, required this.figures});

  factory StationProfit.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return StationProfit(
      stationName: map['stationName'] as String,
      figures: ProfitFigures.fromJson(map),
    );
  }

  final String stationName;
  final ProfitFigures figures;
}

/// One `/profit/by-fuel-type` row: sells only, so no expenses.
class FuelTypeProfit {
  const FuelTypeProfit({
    required this.fuelType,
    required this.revenue,
    required this.costOfFuelSold,
    required this.grossProfit,
  });

  factory FuelTypeProfit.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    Decimal field(String key) => parseDecimal(map[key] as String);
    final type = map['fuelType'];
    return FuelTypeProfit(
      fuelType: type == null ? null : FuelType.fromApi(type),
      revenue: field('revenue'),
      costOfFuelSold: field('costOfFuelSold'),
      grossProfit: field('grossProfit'),
    );
  }

  /// `null` for sells whose fuel tank is gone from the record.
  final FuelType? fuelType;
  final Decimal revenue;
  final Decimal costOfFuelSold;
  final Decimal grossProfit;
}

/// The profit endpoints take Home's filter, always with explicit dates: the
/// API's default end is the last day of the month, Home's is today.
Future<T> _profit<T>(Ref ref, String path, T Function(Object?) decode) => ref
    .read(apiClientProvider)
    .get(path, query: ref.watch(homeFilterProvider).query, decode: decode);

final profitSummaryProvider = FutureProvider.autoDispose(
  (ref) => _profit(ref, '/profit/summary', ProfitFigures.fromJson),
);

/// Ordered as the API sends them, closed stations included.
final profitByStationProvider = FutureProvider.autoDispose(
  (ref) => _profit(
    ref,
    '/profit/by-station',
    (data) => [for (final row in data as List) StationProfit.fromJson(row)],
  ),
);

/// In fuel type order, with the `null` fuel type row last.
final profitByFuelTypeProvider = FutureProvider.autoDispose(
  (ref) => _profit(ref, '/profit/by-fuel-type', (data) {
    final rows = [for (final row in data as List) FuelTypeProfit.fromJson(row)];
    return [
      ...rows.where((r) => r.fuelType != null),
      ...rows.where((r) => r.fuelType == null),
    ];
  }),
);
