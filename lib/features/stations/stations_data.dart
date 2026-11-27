import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../formatting.dart';
import '../home/home_data.dart';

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

/// The stations loaded so far, and the page to load next (`null` when
/// every page is in).
class StationList {
  const StationList(this.rows, this.nextPage, {this.moreFailed = false});

  final List<StationRow> rows;
  final int? nextPage;

  /// The last attempt to load [nextPage] failed; it waits for a Retry.
  final bool moreFailed;
}

/// What the Stations tab's search box holds; empty lists every station.
class StationSearch extends Notifier<String> {
  @override
  String build() => '';

  void set(String search) => state = search.trim();
}

final stationSearchProvider =
    NotifierProvider.autoDispose<StationSearch, String>(StationSearch.new);

const _pageSize = 20;

/// The Stations tab's list for the current search, a page at a time.
class StationListController extends AsyncNotifier<StationList> {
  @override
  Future<StationList> build() {
    _search = ref.watch(stationSearchProvider);
    return _append(const StationList([], 1));
  }

  String _search = '';

  bool _loadingMore = false;

  /// Loads the next page onto the list, if there is one and none is loading.
  /// A failure here leaves the rows already shown in place.
  Future<void> loadMore() async {
    final current = state.value;
    final search = _search;
    if (current?.nextPage == null || _loadingMore || state.isLoading) return;
    _loadingMore = true;
    try {
      final next = await _append(current!);
      // A search typed meanwhile has started a new list; drop this page.
      if (search == _search) state = AsyncData(next);
    } on Object {
      if (search == _search) {
        state = AsyncData(
          StationList(current!.rows, current.nextPage, moreFailed: true),
        );
      }
    } finally {
      _loadingMore = false;
    }
  }

  Future<StationList> _append(StationList list) async {
    final page = await ref
        .read(apiClientProvider)
        .getPage(
          '/stations',
          query: {
            'page': list.nextPage,
            'size': _pageSize,
            if (_search.isNotEmpty) 'search': _search,
          },
          decodeItem: StationRow.fromJson,
        );
    return StationList([...list.rows, ...page.items], page.nextPage);
  }
}

final stationListProvider =
    AsyncNotifierProvider.autoDispose<StationListController, StationList>(
      StationListController.new,
    );
