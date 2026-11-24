import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ttfuel_app/api/api_client.dart';
import 'package:ttfuel_app/api/api_failure.dart';
import 'package:ttfuel_app/session/token_store.dart';

import 'support/harness.dart';

void main() {
  /// The real API client over the HTTP and token-storage seams.
  ApiClient clientOver(FakeApi api, InMemoryTokenStore tokens) {
    final container = ProviderContainer(
      overrides: [
        httpAdapterProvider.overrideWithValue(api),
        tokenStoreProvider.overrideWithValue(tokens),
      ],
    );
    addTearDown(container.dispose);
    return container.read(apiClientProvider);
  }

  Object? passThrough(Object? data) => data;

  test('an expired access token is renewed and the request retried', () async {
    final api = FakeApi()
      ..on('POST', '/auth/refresh', 200, renewedTokenJson)
      ..on('GET', '/stations', 401, unauthenticated)
      ..onFor(
        'GET',
        '/stations',
        200,
        envelope(['Station A']),
        bearer: 'access-2',
      );
    final tokens = InMemoryTokenStore(signedInTokens);

    final stations = await clientOver(
      api,
      tokens,
    ).get('/stations', decode: passThrough);

    expect(stations, ['Station A']);
    expect(api.renewals, 1);
    expect(
      api.sent('GET', '/stations').map((r) => r.headers['Authorization']),
      ['Bearer access-1', 'Bearer access-2'],
    );
    expect(tokens.tokens?.refresh, 'refresh-2');
  });

  test('requests that expire together share one renewal', () async {
    final api = FakeApi()..on('POST', '/auth/refresh', 200, renewedTokenJson);
    for (final path in ['/stations', '/tanks', '/pumps']) {
      api
        ..on('GET', path, 401, unauthenticated)
        ..onFor('GET', path, 200, envelope(path), bearer: 'access-2');
    }
    final client = clientOver(api, InMemoryTokenStore(signedInTokens));

    final results = await Future.wait([
      for (final path in ['/stations', '/tanks', '/pumps'])
        client.get(path, decode: passThrough),
    ]);

    expect(results, ['/stations', '/tanks', '/pumps']);
    expect(api.renewals, 1);
  });

  test('a request still refused after renewal fails without looping', () async {
    final api = FakeApi()
      ..on('POST', '/auth/refresh', 200, renewedTokenJson)
      ..on('GET', '/stations', 401, unauthenticated);

    await expectLater(
      clientOver(
        api,
        InMemoryTokenStore(signedInTokens),
      ).get('/stations', decode: passThrough),
      throwsA(isA<Unauthorized>()),
    );
    expect(api.renewals, 1);
    expect(api.sent('GET', '/stations'), hasLength(2));
  });

  test('signing out during a renewal keeps the session signed out', () async {
    final api = FakeApi()
      ..on('POST', '/auth/refresh', 200, renewedTokenJson)
      ..on('GET', '/stations', 401, unauthenticated);
    final renewal = api.hold('POST', '/auth/refresh');
    final tokens = InMemoryTokenStore(signedInTokens);

    final request = clientOver(
      api,
      tokens,
    ).get('/stations', decode: passThrough);
    await pumpEventQueue();
    expect(api.renewals, 1);
    await tokens.clear();
    renewal.complete();

    await expectLater(request, throwsA(isA<Unauthorized>()));
    expect(tokens.tokens, isNull);
  });

  test(
    'a stale renewal refused after signing in again keeps the new session',
    () async {
      final api = FakeApi()
        ..on('POST', '/auth/refresh', 401, unauthenticated)
        ..on('GET', '/stations', 401, unauthenticated);
      final renewal = api.hold('POST', '/auth/refresh');
      final tokens = InMemoryTokenStore(signedInTokens);

      final request = clientOver(
        api,
        tokens,
      ).get('/stations', decode: passThrough);
      await pumpEventQueue();
      const newSession = TokenPair(access: 'access-9', refresh: 'refresh-9');
      await tokens.write(newSession);
      renewal.complete();

      await expectLater(request, throwsA(isA<Unauthorized>()));
      expect(tokens.tokens?.refresh, 'refresh-9');
    },
  );

  const sessionEnded = 'Your session has ended. Please sign in again.';

  testWidgets('a relaunch whose renewal is refused returns to sign-in', (
    tester,
  ) async {
    final api = FakeApi()..on('POST', '/auth/refresh', 401, unauthenticated);
    final tokens = InMemoryTokenStore(signedInTokens);
    await pumpApp(tester, api: api, tokens: tokens);

    expect(tokens.tokens, isNull);
    expect(fieldLabelled('Password'), findsOneWidget);
    expect(find.text(sessionEnded), findsOneWidget);
    expect(api.sent('GET', '/auth/me'), isEmpty);
  });

  testWidgets(
    'a request whose renewal is refused ends the session and says so',
    (tester) async {
      // Renewed on launch, then made inactive before the profile loads.
      final api = FakeApi()
        ..once('POST', '/auth/refresh', 200, renewedTokenJson)
        ..on('POST', '/auth/refresh', 401, unauthenticated)
        ..on('GET', '/auth/me', 401, unauthenticated);
      final tokens = InMemoryTokenStore(signedInTokens);
      await pumpApp(tester, api: api, tokens: tokens);

      expect(api.renewals, 2);
      expect(api.sent('GET', '/auth/me'), hasLength(1));
      expect(tokens.tokens, isNull);
      expect(fieldLabelled('Password'), findsOneWidget);
      expect(find.text(sessionEnded), findsOneWidget);
    },
  );

  Future<void> leaveAndReturn(WidgetTester tester) async {
    // The steps Android reports when the app goes to the background and back.
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  FakeApi apiRenewingOnLaunch() => FakeApi()
    ..once('POST', '/auth/refresh', 200, renewedTokenJson)
    ..on('GET', '/auth/me', 200, meJson());

  testWidgets('returning to the app renews the session', (tester) async {
    final api = apiRenewingOnLaunch()
      ..on(
        'POST',
        '/auth/refresh',
        200,
        tokenPairJson(access: 'access-3', refresh: 'refresh-3'),
      );
    final tokens = InMemoryTokenStore(signedInTokens);
    await pumpApp(tester, api: api, tokens: tokens);

    await leaveAndReturn(tester);

    expect(api.renewals, 2);
    expect(api.sent('POST', '/auth/refresh').last.data, {
      'refreshToken': 'refresh-2',
    });
    expect(tokens.tokens?.access, 'access-3');
    expect(tokens.tokens?.refresh, 'refresh-3');
    expect(find.text('Home'), findsWidgets);
  });

  testWidgets('returning after the session was ended elsewhere signs out', (
    tester,
  ) async {
    final api = apiRenewingOnLaunch()
      ..on('POST', '/auth/refresh', 401, unauthenticated);
    final tokens = InMemoryTokenStore(signedInTokens);
    await pumpApp(tester, api: api, tokens: tokens);
    expect(find.text('Home'), findsWidgets);

    await leaveAndReturn(tester);

    expect(tokens.tokens, isNull);
    expect(fieldLabelled('Password'), findsOneWidget);
    expect(find.text(sessionEnded), findsOneWidget);
  });

  testWidgets('returning with no connection keeps the session', (tester) async {
    final api = apiRenewingOnLaunch()..offline('POST', '/auth/refresh');
    final tokens = InMemoryTokenStore(signedInTokens);
    await pumpApp(tester, api: api, tokens: tokens);

    await leaveAndReturn(tester);

    expect(api.renewals, 2);
    expect(tokens.tokens?.access, 'access-2');
    expect(find.text('Home'), findsWidgets);
  });

  testWidgets('a relaunch renews the session and stores the new pair', (
    tester,
  ) async {
    final api = FakeApi()
      ..on('POST', '/auth/refresh', 200, renewedTokenJson)
      ..on('GET', '/auth/me', 401, unauthenticated)
      ..onFor('GET', '/auth/me', 200, meJson(), bearer: 'access-2');
    final tokens = InMemoryTokenStore(signedInTokens);
    await pumpApp(tester, api: api, tokens: tokens);

    expect(api.sent('POST', '/auth/refresh').single.data, {
      'refreshToken': 'refresh-1',
    });
    expect(tokens.tokens?.access, 'access-2');
    expect(tokens.tokens?.refresh, 'refresh-2');
    expect(find.text('Home'), findsWidgets);
  });
}
