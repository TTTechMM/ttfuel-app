import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ttfuel_app/api/api_client.dart';
import 'package:ttfuel_app/app.dart';
import 'package:ttfuel_app/clock.dart';
import 'package:ttfuel_app/session/token_store.dart';

/// Seam 1: the HTTP boundary. Each test scripts the responses it needs and
/// can inspect every request the app sent.
class FakeApi implements HttpClientAdapter {
  final _routes = <String, _Reply>{};
  final requests = <RequestOptions>[];

  /// Answer `METHOD /path` (path relative to the API base) with [status] and
  /// a JSON [body].
  void on(String method, String path, int status, [Object? body]) =>
      _routes['$method $path'] = _Reply.json(status, body);

  /// Answer `METHOD /path` as if the phone had no connection.
  void offline(String method, String path) =>
      _routes['$method $path'] = const _Reply.offline();

  /// Requests sent to `METHOD /path`.
  List<RequestOptions> sent(String method, String path) => requests
      .where((r) => r.method == method && _path(r) == path)
      .toList();

  String _path(RequestOptions r) => r.uri.path.replaceFirst('/api/v1', '');

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final reply = _routes['${options.method} ${_path(options)}'];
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

/// Seam 3: a fixed "now" (10:00 Yangon time, 22 Nov 2026).
final fixedNow = DateTime.utc(2026, 11, 22, 3, 30);

/// Boots the real app with the three seams replaced.
Future<void> pumpApp(
  WidgetTester tester, {
  required FakeApi api,
  InMemoryTokenStore? tokens,
  DateTime? now,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        httpAdapterProvider.overrideWithValue(api),
        tokenStoreProvider.overrideWithValue(tokens ?? InMemoryTokenStore()),
        clockProvider.overrideWithValue(() => now ?? fixedNow),
      ],
      child: const TtFuelApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Wraps [data] in the API's response envelope.
Map<String, Object?> envelope(Object? data) => {'message': 'OK', 'data': data};

const signedInTokens = TokenPair(access: 'access-1', refresh: 'refresh-1');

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

Map<String, Object?> meJson({String role = 'owner', String name = 'Aung Aung'}) =>
    envelope({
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
