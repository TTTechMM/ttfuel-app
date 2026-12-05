import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../flavor.dart';
import '../language.dart';
import '../session/session_renewer.dart';
import '../session/token_store.dart';
import 'api_failure.dart';

/// The transport under dio. `null` uses dio's real HTTP client; tests replace
/// it with a scripted fake.
final httpAdapterProvider = Provider<HttpClientAdapter?>((ref) => null);

/// The single client for `ttfuel-api`. Each call hands the response's `data`
/// to [decode]; any failure, including a response the app can't read, comes
/// out as an [ApiFailure].
class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  Future<T> get<T>(
    String path, {
    Map<String, Object?>? query,
    required T Function(Object? data) decode,
  }) => _send(() => _dio.get<Object?>(path, queryParameters: query), decode);

  /// One page of a list endpoint: its items and the next page's number
  /// (`meta.nextPage`), which drives infinite scroll.
  Future<ApiPage<T>> getPage<T>(
    String path, {
    Map<String, Object?>? query,
    required T Function(Object? item) decodeItem,
  }) => _sendForBody(
    () => _dio.get<Object?>(path, queryParameters: query),
    (body) => ApiPage(
      items: [for (final item in body['data'] as List) decodeItem(item)],
      nextPage: (body['meta'] as Map<String, Object?>)['nextPage'] as int?,
    ),
  );

  Future<T> post<T>(
    String path,
    Map<String, Object?> body, {
    required T Function(Object? data) decode,
  }) => _send(() => _dio.post<Object?>(path, data: body), decode);

  Future<T> patch<T>(
    String path,
    Map<String, Object?> body, {
    required T Function(Object? data) decode,
  }) => _send(() => _dio.patch<Object?>(path, data: body), decode);

  Future<void> delete(String path) =>
      _send(() => _dio.delete<Object?>(path), (_) {});

  Future<T> _send<T>(
    Future<Response<Object?>> Function() request,
    T Function(Object? data) decode,
  ) => _sendForBody(request, (body) => decode(body['data']));

  Future<T> _sendForBody<T>(
    Future<Response<Object?>> Function() request,
    T Function(Map<String, Object?> body) decode,
  ) async {
    final Response<Object?> response;
    try {
      response = await request();
    } on DioException catch (e) {
      throw ApiFailure.from(e);
    }
    try {
      return decode(response.data as Map<String, Object?>);
    } on TypeError {
      throw const UnknownFailure(null);
    }
  }
}

/// One page of a list endpoint.
class ApiPage<T> {
  const ApiPage({required this.items, this.nextPage});

  final List<T> items;

  /// The page to ask for next, or `null` on the last page.
  final int? nextPage;
}

/// How long to wait for a connection before calling the phone [Offline].
/// Without it, Android takes about a minute to give up on a dead network.
const connectTimeout = Duration(seconds: 20);

/// A dio pointed at the API that asks for messages in the app's language,
/// and does nothing else to requests.
Dio bareDio(Ref ref) {
  final dio = Dio(
    BaseOptions(baseUrl: apiBaseUrl, connectTimeout: connectTimeout),
  );
  final adapter = ref.watch(httpAdapterProvider);
  if (adapter != null) dio.httpClientAdapter = adapter;
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final language = await ref.read(languageProvider.future);
        options.headers['Accept-Language'] = language.name;
        handler.next(options);
      },
    ),
  );
  return dio;
}

/// A client for the public endpoints (password reset). It never sends the
/// stored tokens, so a link opened on a signed-in phone acts the same.
final publicApiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(bareDio(ref)),
);

final apiClientProvider = Provider<ApiClient>((ref) {
  final dio = bareDio(ref);
  final tokens = ref.watch(tokenStoreProvider);
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final pair = await tokens.read();
        if (pair != null) {
          options.headers['Authorization'] = 'Bearer ${pair.access}';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        final request = error.requestOptions;
        final sentWith = request.headers['Authorization'] as String?;
        if (error.response?.statusCode != 401 ||
            sentWith == null ||
            request.extra[_retried] == true) {
          return handler.next(error);
        }
        try {
          await ref
              .read(sessionRenewerProvider)
              .renew(replacing: sentWith.replaceFirst('Bearer ', ''));
        } on Object {
          // Refused, offline, or storage failed: the original error stands.
          return handler.next(error);
        }
        // onRequest sets the header again from whatever is stored now.
        final retry = request.copyWith(
          headers: {...request.headers}..remove('Authorization'),
          extra: {...request.extra, _retried: true},
        );
        try {
          handler.resolve(await dio.fetch<Object?>(retry));
        } on DioException catch (retryError) {
          handler.next(retryError);
        }
      },
    ),
  );
  return ApiClient(dio);
});

/// Marks a request already retried after a renewal, so it can't loop.
const _retried = 'retriedAfterRenewal';
