import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../home/home_data.dart';
import '../options/options_data.dart';
import 'stations_data.dart';

/// After a fuel tank of station [stationId] is added, edited or deleted,
/// reloads everything that lists tanks: station detail, the station list
/// (its tank counts), Home's stock, and the forms' tank and pump pickers
/// (each pump is named after its tank).
void fuelTanksChanged(WidgetRef ref, int stationId) => ref
  ..invalidate(stationDetailProvider(stationId))
  ..invalidate(stationListProvider)
  ..invalidate(stockProvider)
  ..invalidate(fuelTankOptionsProvider(stationId))
  ..invalidate(fuelPumpOptionsProvider(stationId));
