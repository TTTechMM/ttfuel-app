import 'package:dio/dio.dart';

/// Why an API call failed. Screens handle these, never dio's exceptions.
sealed class ApiFailure implements Exception {
  const ApiFailure(this.message);

  /// The API's own message (already in the requested language), if any.
  final String? message;

  static ApiFailure from(DioException e) {
    if (const {
      DioExceptionType.connectionError,
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
    }.contains(e.type)) {
      return const Offline();
    }
    final body = e.response?.data;
    final message = body is Map ? body['message'] as String? : null;
    return switch (e.response?.statusCode) {
      400 => Rejected(message, _fieldErrors(body)),
      401 => Unauthorized(message),
      403 => Forbidden(message),
      404 => NotFound(message),
      429 => RateLimited(message),
      _ => UnknownFailure(message),
    };
  }
}

/// `400`: validation or a business rule rejected the request. [errors] maps
/// camelCase field names to their messages; it is empty when the refusal
/// isn't tied to a field.
final class Rejected extends ApiFailure {
  const Rejected(super.message, this.errors);

  final Map<String, List<String>> errors;

  /// The first message for [field], to show under it.
  String? errorFor(String field) => errors[field]?.firstOrNull;
}

/// `403`: this role may not do that.
final class Forbidden extends ApiFailure {
  const Forbidden(super.message);
}

/// `404`: it doesn't exist, or isn't visible to this person.
final class NotFound extends ApiFailure {
  const NotFound(super.message);
}

/// `401`: bad credentials, or the session has ended.
final class Unauthorized extends ApiFailure {
  const Unauthorized(super.message);
}

/// `429`: too many attempts; wait and retry.
final class RateLimited extends ApiFailure {
  const RateLimited(super.message);
}

/// No connection, or the API didn't answer in time.
final class Offline extends ApiFailure {
  const Offline() : super(null);
}

final class UnknownFailure extends ApiFailure {
  const UnknownFailure(super.message);
}

Map<String, List<String>> _fieldErrors(Object? body) {
  final errors = body is Map ? body['errors'] : null;
  if (errors is! Map) return const {};
  return {
    for (final MapEntry(:key, :value) in errors.entries)
      if (value is List) key as String: value.cast<String>(),
  };
}
