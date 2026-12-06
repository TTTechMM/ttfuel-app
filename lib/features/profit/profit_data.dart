import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../api/api_enum.dart';
import '../../formatting.dart';
import '../../fuel_type.dart';
import '../home/home_filter.dart';

/// [key] of [map] as a [Decimal], or `null` when the API left it out.
Decimal? _optional(Map<String, Object?> map, String key) {
  final value = map[key] as String?;
  return value == null ? null : parseDecimal(value);
}

/// Revenue, Cost of Fuel Sold, Gross Profit, Expenses and Net Profit for a
/// period, as `/profit/summary` and each `/profit/by-station` row send them.
///
/// The API leaves Cost of Fuel Sold, Gross Profit and Net Profit out for a
/// manager, so they are `null` when left out. Whether they are shown is for
/// the role rules to say, not for whether they were sent.
class ProfitFigures {
  const ProfitFigures({
    required this.revenue,
    required this.expenses,
    this.costOfFuelSold,
    this.grossProfit,
    this.netProfit,
  });

  factory ProfitFigures.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return ProfitFigures(
      revenue: parseDecimal(map['revenue'] as String),
      expenses: parseDecimal(map['expenses'] as String),
      costOfFuelSold: _optional(map, 'costOfFuelSold'),
      grossProfit: _optional(map, 'grossProfit'),
      netProfit: _optional(map, 'netProfit'),
    );
  }

  final Decimal revenue;
  final Decimal expenses;
  final Decimal? costOfFuelSold;
  final Decimal? grossProfit;
  final Decimal? netProfit;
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

/// One `/profit/by-fuel-type` row: sells only, so no expenses. Cost of
/// Fuel Sold and Gross Profit are `null` when the API left them out, as it
/// does for a manager.
class FuelTypeProfit {
  const FuelTypeProfit({
    required this.fuelType,
    required this.revenue,
    this.costOfFuelSold,
    this.grossProfit,
  });

  factory FuelTypeProfit.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    final type = map['fuelType'];
    return FuelTypeProfit(
      fuelType: type == null ? null : FuelType.values.fromApi(type),
      revenue: parseDecimal(map['revenue'] as String),
      costOfFuelSold: _optional(map, 'costOfFuelSold'),
      grossProfit: _optional(map, 'grossProfit'),
    );
  }

  /// `null` for sells whose fuel tank is gone from the record.
  final FuelType? fuelType;
  final Decimal revenue;
  final Decimal? costOfFuelSold;
  final Decimal? grossProfit;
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
