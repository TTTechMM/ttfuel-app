import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../session/token_store.dart';
import 'api_failure.dart';

/// The API's base URL, set at build time with `--dart-define=API_BASE_URL=…`.
/// Defaults to the dev API on the host Mac as seen from the Android emulator.
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:3000/api/v1',
);

/// The transport under dio. `null` uses dio's real HTTP client; tests replace
/// it with a scripted fake.
final httpAdapterProvider = Provider<HttpClientAdapter?>((ref) => null);

/// The single client for `ttfuel-api`. Each call hands the response's `data`
/// to [decode]; any failure, including a response the app can't read, comes
/// out as an [ApiFailure].
class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  Future<T> get<T>(String path, {required T Function(Object? data) decode}) =>
      _send(() => _dio.get<Object?>(path), decode);

  Future<T> post<T>(
    String path,
    Map<String, Object?> body, {
    required T Function(Object? data) decode,
  }) => _send(() => _dio.post<Object?>(path, data: body), decode);

  Future<void> delete(String path) =>
      _send(() => _dio.delete<Object?>(path), (_) {});

  Future<T> _send<T>(
    Future<Response<Object?>> Function() request,
    T Function(Object? data) decode,
  ) async {
    final Response<Object?> response;
    try {
      response = await request();
    } on DioException catch (e) {
      throw ApiFailure.from(e);
    }
    try {
      return decode((response.data as Map<String, Object?>)['data']);
    } on TypeError {
      throw const UnknownFailure(null);
    }
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final dio = Dio(BaseOptions(baseUrl: apiBaseUrl));
  final adapter = ref.watch(httpAdapterProvider);
  if (adapter != null) dio.httpClientAdapter = adapter;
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
    ),
  );
  return ApiClient(dio);
});
