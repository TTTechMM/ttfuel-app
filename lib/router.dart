import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'api/api_enum.dart';
import 'features/account/change_password_screen.dart';
import 'features/account/company_screen.dart';
import 'features/account/profile_screen.dart';
import 'features/home/home_screen.dart';
import 'features/language/language_screen.dart';
import 'features/more/more_screen.dart';
import 'features/profit/profit_screen.dart';
import 'features/shell/shell_screen.dart';
import 'features/sign_in/create_own_password_screen.dart';
import 'features/sign_in/forgot_password_screen.dart';
import 'features/sign_in/reset_password_screen.dart';
import 'features/sign_in/sign_in_screen.dart';
import 'features/transactions/record_transaction_screen.dart';
import 'features/transactions/transaction_detail_screen.dart';
import 'features/transactions/transactions_screen.dart';
import 'features/stations/fuel_tank_form_screen.dart';
import 'features/stations/station_list_screen.dart';
import 'features/stations/station_edit_screen.dart';
import 'features/stations/station_routes.dart';
import 'features/users/user_detail_screen.dart';
import 'features/users/user_form_screen.dart';
import 'features/users/users_screen.dart';
import 'features/web/use_android_app_screen.dart';
import 'running_on.dart';
import 'session/role_rules.dart';
import 'session/session.dart';
import 'transaction_type.dart';
import 'widgets/failure_view.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final location = state.matchedLocation;
      // Android users get the Android app; in their browser the Web App
      // shows nothing else.
      if (ref.read(runningOnProvider) == RunningOn.androidBrowser) {
        return location == UseAndroidAppScreen.location
            ? null
            : UseAndroidAppScreen.location;
      }
      if (location == UseAndroidAppScreen.location) return '/';
      final session = ref.read(sessionProvider);
      // Open to anyone, signed in or not, even while the session loads: a
      // Password Reset Link can start the app.
      if (_publicLocations.contains(location)) return null;
      if (session.isLoading && !session.hasValue) return '/';
      if (session.hasError && !session.hasValue) return '/unavailable';
      final signedIn = session.value != null;
      if (!signedIn) return location == '/sign-in' ? null : '/sign-in';
      // Nothing else opens until the owner replaces a Temporary Password.
      const createOwnPassword = CreateOwnPasswordScreen.location;
      if (session.requireValue!.hasTemporaryPassword) {
        return location == createOwnPassword ? null : createOwnPassword;
      }
      const entryPoints = {'/', '/sign-in', '/unavailable', createOwnPassword};
      if (entryPoints.contains(location)) return '/home';
      return _awayFromOwnerOnly(session.requireValue!.role, state);
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(
        path: '/unavailable',
        builder: (_, _) => Consumer(
          builder: (context, ref, _) => Scaffold(
            body: FailureView(
              error: ref.watch(sessionProvider).error ?? '',
              onRetry: () => ref.invalidate(sessionProvider),
            ),
          ),
        ),
      ),
      GoRoute(path: '/sign-in', builder: (_, _) => const SignInScreen()),
      GoRoute(
        path: UseAndroidAppScreen.location,
        builder: (_, _) => const UseAndroidAppScreen(),
      ),
      GoRoute(
        path: ForgotPasswordScreen.location,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: resetPasswordLocation,
        builder: (_, state) =>
            ResetPasswordScreen(token: state.uri.queryParameters['token']),
      ),
      GoRoute(
        path: CreateOwnPasswordScreen.location,
        builder: (_, _) => const CreateOwnPasswordScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => ShellScreen(shell: shell, tabs: _tabs),
        branches: [
          for (final tab in _tabs)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: tab.path,
                  builder: (c, _) => tab.build(c),
                  routes: tab.routes,
                ),
              ],
            ),
        ],
      ),
    ],
  );
});

/// Screens anyone may open: asking for a Password Reset Link, and where the
/// link lands.
const _publicLocations = {ForgotPasswordScreen.location, resetPasswordLocation};

/// Where a [role] that may not see the screen at [state] goes instead: the
/// screen above it. `null` when it may.
String? _awayFromOwnerOnly(Role role, GoRouterState state) {
  final path = state.fullPath;
  if (path == '/more/${CompanyScreen.path}' && !role.canManageCompany) {
    return '/more';
  }
  if (path == '/stations/${StationEditScreen.addPath}' &&
      !role.canManageStations) {
    return '/stations';
  }
  const tankForms = {FuelTankFormScreen.addPath, FuelTankFormScreen.editPath};
  if (!role.canManageFuelTanks &&
      tankForms.any((form) => path == '/stations/:id/$form')) {
    return '/stations/${state.pathParameters['id']}';
  }
  return null;
}

/// The bottom tabs, in order.
final _tabs = [
  ShellTab(
    '/home',
    (l) => l.tabHome,
    Icons.home_outlined,
    screen: (_) => const HomeScreen(),
    routes: [
      GoRoute(path: ProfitScreen.path, builder: (_, _) => const ProfitScreen()),
    ],
  ),
  ShellTab(
    '/transactions',
    (l) => l.tabTransactions,
    Icons.receipt_long_outlined,
    screen: (_) => const TransactionsScreen(),
    routes: [
      GoRoute(
        path: RecordTransactionScreen.path,
        builder: (_, state) => RecordTransactionScreen(
          type: TransactionType.values.fromApi(state.pathParameters['type']),
        ),
      ),
      GoRoute(
        path: ':id',
        builder: (_, state) =>
            TransactionDetailScreen(id: int.parse(state.pathParameters['id']!)),
      ),
    ],
  ),
  ShellTab(
    '/stations',
    (l) => l.tabStations,
    Icons.local_gas_station_outlined,
    screen: (_) => const StationListScreen(),
    routes: stationRoutes,
  ),
  ShellTab(
    '/more',
    (l) => l.tabMore,
    Icons.menu,
    screen: (_) => const MoreScreen(),
    offersUpdate: true,
    routes: [
      GoRoute(
        path: UsersScreen.path,
        builder: (_, _) => const UsersScreen(),
        routes: [
          GoRoute(
            path: CreateUserScreen.path,
            builder: (_, _) => const CreateUserScreen(),
          ),
          GoRoute(
            path: UserDetailScreen.path,
            builder: (_, state) =>
                UserDetailScreen(id: int.parse(state.pathParameters['id']!)),
            routes: [
              GoRoute(
                path: EditUserScreen.path,
                builder: (_, state) =>
                    EditUserScreen(id: int.parse(state.pathParameters['id']!)),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: CompanyScreen.path,
        builder: (_, _) => const CompanyScreen(),
      ),
      GoRoute(
        path: ProfileScreen.path,
        builder: (_, _) => const ProfileScreen(),
      ),
      GoRoute(
        path: ChangePasswordScreen.path,
        builder: (_, _) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: LanguageScreen.path,
        builder: (_, _) => const LanguageScreen(),
      ),
    ],
  ),
];
