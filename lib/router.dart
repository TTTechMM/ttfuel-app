import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/more/more_screen.dart';
import 'features/shell/shell_screen.dart';
import 'features/sign_in/sign_in_screen.dart';
import 'session/session.dart';
import 'widgets/failure_view.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final at = state.matchedLocation;
      if (session.isLoading && !session.hasValue) return '/';
      if (session.hasError && !session.hasValue) return '/unavailable';
      final signedIn = session.value != null;
      if (!signedIn) return at == '/sign-in' ? null : '/sign-in';
      if (const {'/', '/sign-in', '/unavailable'}.contains(at)) return '/home';
      return null;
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
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => ShellScreen(shell: shell),
        branches: [
          for (final (path, title) in [
            ('/home', 'Home'),
            ('/transactions', 'Transactions'),
            ('/stations', 'Stations'),
          ])
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: path,
                  builder: (_, _) => PlaceholderTab(title: title),
                ),
              ],
            ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/more', builder: (_, _) => const MoreScreen()),
            ],
          ),
        ],
      ),
    ],
  );
});
