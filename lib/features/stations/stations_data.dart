import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../api/paged_list.dart';
import '../../formatting.dart';
import '../home/home_data.dart';
import '../options/options_data.dart';

/// `GET /stations/:id`: a station's details and its equipment.
class StationDetail {
  const StationDetail({
    required this.id,
    required this.name,
    required this.phone,
    required this.address,
    required this.tanks,
  });

  factory StationDetail.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return StationDetail(
      id: map['id'] as int,
      name: map['name'] as String,
      phone: map['phone'] as String?,
      address: map['address'] as String?,
      tanks: [
        for (final tank in map['fuelTanks'] as List) StationTank.fromJson(tank),
      ],
    );
  }

  final int id;
  final String name;
  final String? phone;
  final String? address;
  final List<StationTank> tanks;
}

/// A fuel tank on station detail: its stock, its Current Cost, and the fuel
/// pumps that draw from it.
class StationTank {
  const StationTank({
    required this.id,
    required this.stock,
    required this.currentCost,
    required this.pumps,
  });

  factory StationTank.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return StationTank(
      id: map['id'] as int,
      stock: TankStock.fromJson(map),
      currentCost: parseDecimal(map['currentCost'] as String),
      pumps: [
        for (final pump in map['fuelPumps'] as List) StationPump.fromJson(pump),
      ],
    );
  }

  final int id;
  final TankStock stock;
  final Decimal currentCost;

  /// The fuel pumps that draw from this tank.
  final List<StationPump> pumps;
}

/// A fuel pump on station detail.
class StationPump {
  const StationPump({required this.id, required this.name});

  factory StationPump.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return StationPump(id: map['id'] as int, name: map['name'] as String);
  }

  final int id;
  final String name;
}

/// Loaded fresh each time a station opens (ADR-0001).
final stationDetailProvider = FutureProvider.autoDispose.family(
  (ref, int id) => ref
      .read(apiClientProvider)
      .get('/stations/$id', decode: StationDetail.fromJson),
);

/// A row of `GET /stations`: a station and how much equipment it has.
class StationRow {
  const StationRow({
    required this.id,
    required this.name,
    required this.tankCount,
    required this.pumpCount,
  });

  factory StationRow.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return StationRow(
      id: map['id'] as int,
      name: map['name'] as String,
      tankCount: map['fuelTanksCount'] as int,
      pumpCount: map['fuelPumpsCount'] as int,
    );
  }

  final int id;
  final String name;
  final int tankCount;
  final int pumpCount;
}

/// What the Stations tab's search box holds; empty lists every station.
class StationSearch extends Notifier<String> {
  @override
  String build() => '';

  void set(String search) => state = search.trim();
}

final stationSearchProvider =
    NotifierProvider.autoDispose<StationSearch, String>(StationSearch.new);

/// The Stations tab's list for the current search, a page at a time.
class StationListController extends PagedListController<StationRow> {
  @override
  String get path => '/stations';

  @override
  StationRow decodeItem(Object? json) => StationRow.fromJson(json);

  @override
  Map<String, Object?> watchQuery() {
    final search = ref.watch(stationSearchProvider);
    return {if (search.isNotEmpty) 'search': search};
  }
}

final stationListProvider =
    AsyncNotifierProvider.autoDispose<
      StationListController,
      PagedList<StationRow>
    >(StationListController.new);

/// After a station is added, edited or deleted, reloads everywhere its name
/// or details show: its detail, the station list, Home's stock and the
/// station pickers.
void stationsChanged(WidgetRef ref, int stationId) => ref
  ..invalidate(stationDetailProvider(stationId))
  ..invalidate(stationListProvider)
  ..invalidate(stockProvider)
  ..invalidate(stationOptionsProvider);
