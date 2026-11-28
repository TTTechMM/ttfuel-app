import 'package:go_router/go_router.dart';

import 'fuel_pump_screen.dart';
import 'fuel_tank_form_screen.dart';
import 'station_detail_screen.dart';
import 'station_edit_screen.dart';

/// The screens pushed inside the Stations tab: `/stations/new`,
/// `/stations/:id` and what opens from it.
final stationRoutes = <RouteBase>[
  // Before `:id`, which would otherwise take `new` as an id.
  GoRoute(
    path: StationEditScreen.addPath,
    builder: (_, _) => const StationEditScreen.add(),
  ),
  GoRoute(
    path: ':id',
    builder: (_, state) => StationDetailScreen(id: _id(state)),
    routes: [
      GoRoute(
        path: StationEditScreen.path,
        builder: (_, state) => StationEditScreen(id: _id(state)),
      ),
      GoRoute(
        path: FuelTankFormScreen.addPath,
        builder: (_, state) => FuelTankFormScreen(stationId: _id(state)),
      ),
      GoRoute(
        path: FuelTankFormScreen.editPath,
        builder: (_, state) => FuelTankFormScreen(
          stationId: _id(state),
          tankId: int.parse(state.pathParameters['tankId']!),
        ),
      ),
      GoRoute(
        path: FuelPumpScreen.addPath,
        builder: (_, state) => FuelPumpScreen(stationId: _id(state)),
      ),
      GoRoute(
        path: FuelPumpScreen.editPath,
        builder: (_, state) => FuelPumpScreen(
          stationId: _id(state),
          pumpId: int.parse(state.pathParameters['pumpId']!),
        ),
      ),
    ],
  ),
];

int _id(GoRouterState state) => int.parse(state.pathParameters['id']!);
