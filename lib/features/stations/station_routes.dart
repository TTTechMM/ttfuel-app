import 'package:go_router/go_router.dart';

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
    ],
  ),
];

int _id(GoRouterState state) => int.parse(state.pathParameters['id']!);
