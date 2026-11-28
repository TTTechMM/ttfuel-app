import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../api/api_enum.dart';
import '../../fuel_type.dart';
import '../../formatting.dart';
import 'home_filter.dart';

/// `GET /transactions/summary`: what moved in Home's period.
class TransactionSummary {
  const TransactionSummary({
    required this.buyAmount,
    required this.sellAmount,
    required this.expenseAmount,
    required this.buyLiter,
    required this.sellLiter,
  });

  factory TransactionSummary.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    Decimal field(String key) => parseDecimal(map[key] as String);
    return TransactionSummary(
      buyAmount: field('buyAmount'),
      sellAmount: field('sellAmount'),
      expenseAmount: field('expenseAmount'),
      buyLiter: field('buyLiter'),
      sellLiter: field('sellLiter'),
    );
  }

  final Decimal buyAmount;
  final Decimal sellAmount;
  final Decimal expenseAmount;
  final Decimal buyLiter;
  final Decimal sellLiter;
}

final transactionSummaryProvider = FutureProvider.autoDispose((ref) {
  final filter = ref.watch(homeFilterProvider);
  return ref
      .read(apiClientProvider)
      .get(
        '/transactions/summary',
        query: filter.query,
        decode: TransactionSummary.fromJson,
      );
});

/// A station and the stock of each of its fuel tanks.
class StationStock {
  const StationStock({required this.name, required this.tanks});

  factory StationStock.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return StationStock(
      name: map['name'] as String,
      tanks: [
        for (final tank in map['fuelTanks'] as List) TankStock.fromJson(tank),
      ],
    );
  }

  final String name;
  final List<TankStock> tanks;
}

/// A fuel tank's Current Amount against its capacity, in liters.
class TankStock {
  const TankStock({
    required this.name,
    required this.fuelType,
    required this.currentAmount,
    required this.capacity,
  });

  factory TankStock.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return TankStock(
      name: map['name'] as String,
      fuelType: FuelType.values.fromApi(map['fuelType']),
      currentAmount: parseDecimal(map['currentAmount'] as String),
      capacity: parseDecimal(map['capacity'] as String),
    );
  }

  final String name;
  final FuelType fuelType;
  final Decimal currentAmount;
  final Decimal capacity;

  /// How full the tank is, from 0 to 1, for drawing its bar only.
  double get fill {
    if (capacity <= Decimal.zero) return 0;
    return (currentAmount / capacity).toDouble().clamp(0, 1);
  }
}

/// The most stations one request returns; a company rarely needs a second.
const _stationsPerPage = 100;

/// Every station with its fuel tanks' stock, page after page until
/// `meta.nextPage` runs out. Not narrowed by Home's filter: stock is now,
/// not a period.
final stockProvider = FutureProvider.autoDispose((ref) async {
  final api = ref.read(apiClientProvider);
  final stations = <StationStock>[];
  int? page = 1;
  while (page != null) {
    final next = await api.getPage(
      '/stations',
      query: {'include': 'fuelTanks', 'page': page, 'size': _stationsPerPage},
      decodeItem: StationStock.fromJson,
    );
    stations.addAll(next.items);
    page = next.nextPage;
  }
  return stations;
});

/// A choice in a picker: `{ id, name }` from `/options/*`.
class PickerOption {
  const PickerOption(this.id, this.name);

  factory PickerOption.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return PickerOption(map['id'] as int, map['name'] as String);
  }

  final int id;
  final String name;
}

/// The stations Home can be filtered to.
final stationOptionsProvider = FutureProvider.autoDispose(
  (ref) => ref
      .read(apiClientProvider)
      .get(
        '/options/stations',
        query: {'pagination': false},
        decode: (data) => [
          for (final option in data as List) PickerOption.fromJson(option),
        ],
      ),
);
