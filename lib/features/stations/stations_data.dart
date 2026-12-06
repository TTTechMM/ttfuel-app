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
    required this.managers,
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
      managers: [
        for (final manager in map['managers'] as List? ?? const [])
          PickerOption.fromJson(manager),
      ],
    );
  }

  final int id;
  final String name;
  final String? phone;
  final String? address;
  final List<StationTank> tanks;

  /// The managers whose Station Access holds this station, in
  /// the API's order. Read-only: Station Access is set from the manager's
  /// side.
  final List<PickerOption> managers;
}

/// A fuel tank on station detail: its stock, its Current Cost, and the fuel
/// pumps that draw from it.
class StationTank {
  const StationTank({
    required this.id,
    required this.stock,
    this.currentCost,
    required this.pumps,
  });

  factory StationTank.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return StationTank(
      id: map['id'] as int,
      stock: TankStock.fromJson(map),
      currentCost: switch (map['currentCost']) {
        final String cost => parseDecimal(cost),
        _ => null,
      },
      pumps: [
        for (final pump in map['fuelPumps'] as List) StationPump.fromJson(pump),
      ],
    );
  }

  final int id;
  final TankStock stock;

  /// Left out of a manager's response: Current Cost is the owner's alone.
  final Decimal? currentCost;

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

/// The Stations tab's list, a page at a time.
class StationListController extends PagedListController<StationRow> {
  @override
  String get path => '/stations';

  @override
  StationRow decodeItem(Object? json) => StationRow.fromJson(json);

  @override
  Map<String, Object?> watchQuery() => const {};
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
