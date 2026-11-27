import 'package:go_router/go_router.dart';

import 'fuel_tank_form_screen.dart';
import 'station_detail_screen.dart';
import 'station_edit_screen.dart';

/// The screens pushed inside the Stations tab: `/stations/:id` and what
/// opens from it.
final stationRoutes = <RouteBase>[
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
    ],
  ),
];

int _id(GoRouterState state) => int.parse(state.pathParameters['id']!);
