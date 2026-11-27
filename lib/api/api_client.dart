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

  /// One page of a list endpoint: its rows, each read by [decodeRow], and
  /// the next page's number from `meta.nextPage`.
  Future<Page<T>> getPage<T>(
    String path, {
    Map<String, Object?>? query,
    required T Function(Object? row) decodeRow,
  }) =>
      _sendBody(() => _dio.get<Object?>(path, queryParameters: query), (body) {
        final meta = body['meta'] as Map<String, Object?>?;
        return Page([
          for (final row in body['data'] as List) decodeRow(row),
        ], nextPage: meta?['nextPage'] as int?);
      });

  Future<T> _send<T>(
    Future<Response<Object?>> Function() request,
    T Function(Object? data) decode,
  ) => _sendBody(request, (body) => decode(body['data']));

  /// Sends [request] and hands the whole response envelope to [decode].
  Future<T> _sendBody<T>(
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

/// One page of a list, and the number of the page after it (`null` on the
/// last page).
class Page<T> {
  const Page(this.rows, {this.nextPage});

  final List<T> rows;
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
