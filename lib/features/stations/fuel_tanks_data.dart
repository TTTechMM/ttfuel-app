import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../home/home_data.dart';
import 'stations_data.dart';

/// After a fuel tank of station [stationId] is added, edited or deleted,
/// reloads everything that lists tanks: station detail, the station list
/// (its tank counts) and Home's stock.
void fuelTanksChanged(WidgetRef ref, int stationId) => ref
  ..invalidate(stationDetailProvider(stationId))
  ..invalidate(stationListProvider)
  ..invalidate(stockProvider);
