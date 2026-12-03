import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ttfuel_app/api/api_client.dart';
import 'package:ttfuel_app/app.dart';
import 'package:ttfuel_app/clock.dart';
import 'package:ttfuel_app/language.dart';
import 'package:ttfuel_app/router.dart';
import 'package:ttfuel_app/session/token_store.dart';
import 'package:ttfuel_app/theme.dart';
import 'package:ttfuel_app/transaction_type.dart';
import 'package:ttfuel_app/widgets/transaction_type_icon.dart';

/// Seam 1: the HTTP boundary. Each test scripts the responses it needs and
/// can inspect every request the app sent.
class FakeApi implements HttpClientAdapter {
  final _routes = <String, _Reply>{};
  final _once = <String, List<_Reply>>{};
  final _held = <String, Completer<void>>{};
  final requests = <RequestOptions>[];

  /// Answer `METHOD /path` (path relative to the API base) with [status] and
  /// a JSON [body].
  void on(String method, String path, int status, [Object? body]) =>
      onFor(method, path, status, body);

  /// Like [on], but only for requests sent with the access token [bearer].
  void onFor(
    String method,
    String path,
    int status,
    Object? body, {
    String? bearer,
  }) => _routes[_key(method, path, bearer)] = _Reply.json(status, body);

  /// Answer the next `METHOD /path` with [status] and [body], before falling
  /// back to the standing reply. Queued replies are used in order.
  void once(String method, String path, int status, [Object? body]) =>
      (_once[_key(method, path)] ??= []).add(_Reply.json(status, body));

  /// Hold replies to `METHOD /path` until the returned completer completes,
  /// so a test can act while that request is in flight.
  Completer<void> hold(String method, String path) =>
      _held[_key(method, path)] = Completer<void>();

  /// Answer `METHOD /path` as if the phone had no connection.
  void offline(String method, String path) =>
      _routes['$method $path'] = const _Reply.offline();

  /// Requests sent to `METHOD /path`.
  List<RequestOptions> sent(String method, String path) =>
      requests.where((r) => r.method == method && _path(r) == path).toList();

  /// How many times `POST /auth/refresh` was called.
  int get renewals => sent('POST', '/auth/refresh').length;

  String _path(RequestOptions r) => r.uri.path.replaceFirst('/api/v1', '');

  String _key(String method, String path, [String? bearer]) =>
      bearer == null ? '$method $path' : '$method $path @$bearer';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options.copyWith(headers: {...options.headers}));
    final auth = options.headers['Authorization'] as String?;
    final bearer = auth?.replaceFirst('Bearer ', '');
    final queued = _once[_key(options.method, _path(options))];
    final reply =
        (queued != null && queued.isNotEmpty ? queued.removeAt(0) : null) ??
        _routes[_key(options.method, _path(options), bearer)] ??
        _routes[_key(options.method, _path(options))];
    // Let concurrent requests overlap, as they would on a real network.
    await Future<void>.delayed(Duration.zero);
    await _held[_key(options.method, _path(options))]?.future;
    if (reply == null) {
      throw StateError('No fake reply for ${options.method} ${_path(options)}');
    }
    if (reply.offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'fake offline',
      );
    }
    return ResponseBody.fromString(
      jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Reply {
  const _Reply.json(this.status, this.body) : offline = false;
  const _Reply.offline() : status = 0, body = null, offline = true;
  final int status;
  final Object? body;
  final bool offline;
}

/// Seam 2: token storage, in memory.
class InMemoryTokenStore implements TokenStore {
  InMemoryTokenStore([this.tokens]);
  TokenPair? tokens;

  @override
  Future<TokenPair?> read() async => tokens;

  @override
  Future<void> write(TokenPair pair) async => tokens = pair;

  @override
  Future<void> clear() async => tokens = null;
}

/// Also seam 2: the language choice, kept on the phone beside the tokens.
class InMemoryLanguageStore implements LanguageStore {
  InMemoryLanguageStore([this.language]);
  AppLanguage? language;

  @override
  Future<AppLanguage?> read() async => language;

  @override
  Future<void> write(AppLanguage language) async => this.language = language;
}

/// Seam 3: a fixed "now" (10:00 Yangon time, 22 Nov 2026).
final fixedNow = DateTime.utc(2026, 11, 22, 3, 30);

/// Boots the real app with the three seams replaced. Seam 2 covers all
/// storage on the phone: the tokens and the language choice.
///
/// The app starts in English unless [language] says otherwise, so most tests
/// read in English; pass an empty [InMemoryLanguageStore] for a fresh install.
Future<void> pumpApp(
  WidgetTester tester, {
  required FakeApi api,
  InMemoryTokenStore? tokens,
  InMemoryLanguageStore? language,
  DateTime? now,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      retry: noAutomaticRetry,
      overrides: [
        httpAdapterProvider.overrideWithValue(api),
        tokenStoreProvider.overrideWithValue(tokens ?? InMemoryTokenStore()),
        languageStoreProvider.overrideWithValue(
          language ?? InMemoryLanguageStore(AppLanguage.en),
        ),
        clockProvider.overrideWithValue(() => now ?? fixedNow),
      ],
      child: const TtFuelApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Shrinks the test screen to a small Android phone (360 × 690 logical
/// pixels) for the rest of the test, so a long name that would overflow on
/// a phone overflows here too.
void usePhoneScreen(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(360, 690)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Sends the app to the background and back, as on Android.
Future<void> leaveAndReturn(WidgetTester tester) async {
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

/// Wraps [data] in the API's response envelope.
Map<String, Object?> envelope(Object? data) => {'message': 'OK', 'data': data};

/// Wraps [rows] as one page of a list endpoint: the envelope plus `meta`.
Map<String, Object?> pageJson(
  List<Object?> rows, {
  int? nextPage,
  int page = 1,
}) => {
  ...envelope(rows),
  'meta': {
    'totalItems': rows.length,
    'totalPages': nextPage ?? page,
    'page': page,
    'size': 20,
    'nextPage': nextPage,
    'previousPage': page > 1 ? page - 1 : null,
  },
};

/// `GET /options/stations` for the company's two stations.
final stationOptionsJson = envelope([
  {'id': 1, 'name': 'Hlaing Station'},
  {'id': 2, 'name': 'Mayangone Station'},
]);

const signedInTokens = TokenPair(access: 'access-1', refresh: 'refresh-1');

/// What `POST /auth/refresh` hands back for [signedInTokens].
final renewedTokenJson = tokenPairJson(
  access: 'access-2',
  refresh: 'refresh-2',
);

/// The API's body for a `401`.
const unauthenticated = {'message': 'Unauthenticated.'};

Map<String, Object?> tokenPairJson({
  String access = 'access-1',
  String refresh = 'refresh-1',
}) => envelope({
  'tokenType': 'Bearer',
  'accessToken': access,
  'accessTokenExpiresIn': 900,
  'refreshToken': refresh,
  'refreshTokenExpiresIn': 2592000,
});

Map<String, Object?> meJson({
  String role = 'owner',
  String name = 'Aung Aung',
}) => envelope({
  'id': 1,
  'name': name,
  'email': '$role@gmail.com',
  'phone': '09123456789',
  'role': role,
  'status': 'active',
  'address': null,
  'companyId': 7,
  'company': {'id': 7, 'name': 'TT Fuel Co'},
});

Finder fieldLabelled(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(TextField));

/// Opens [location] as a link from outside the app would, past the screens
/// that lead to it.
Future<void> openLink(WidgetTester tester, String location) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(TtFuelApp)),
  );
  container.read(routerProvider).go(location);
  await tester.pumpAndSettle();
}

/// The avatar leading the list row that shows [text].
CircleAvatar avatarInRow(WidgetTester tester, String text) =>
    tester.widget<CircleAvatar>(
      find.descendant(
        of: find.ancestor(of: find.text(text), matching: find.byType(ListTile)),
        matching: find.byType(CircleAvatar),
      ),
    );

/// Checks the row showing [text] leads with [type]'s icon in its light-theme
/// colours (the palette itself is pinned in branding_test.dart).
void expectRowWearsType(
  WidgetTester tester,
  String text,
  TransactionType type,
) {
  final avatar = avatarInRow(tester, text);
  final icon = avatar.child! as Icon;
  final swatch = TransactionTypeColors.light.of(type);
  expect(avatar.backgroundColor, swatch.background, reason: text);
  expect(icon.icon, type.icon, reason: text);
  expect(icon.color, swatch.foreground, reason: text);
}
