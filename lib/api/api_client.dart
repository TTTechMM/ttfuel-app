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

/// The single client for `ttfuel-api`. Returns each response's `data`.
class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  Future<Object?> get(String path) => _send(() => _dio.get<Object?>(path));

  Future<Object?> post(String path, Map<String, Object?> body) =>
      _send(() => _dio.post<Object?>(path, data: body));

  Future<Object?> delete(String path) =>
      _send(() => _dio.delete<Object?>(path));

  Future<Object?> _send(Future<Response<Object?>> Function() request) async {
    try {
      final response = await request();
      return (response.data as Map<String, Object?>)['data'];
    } on DioException catch (e) {
      throw ApiFailure.from(e);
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
