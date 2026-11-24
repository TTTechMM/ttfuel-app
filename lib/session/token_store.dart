import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The access and refresh tokens issued by the API.
class TokenPair {
  const TokenPair({required this.access, required this.refresh});

  /// Reads the `data` of a `POST /auth/token` or `/auth/refresh` response.
  factory TokenPair.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return TokenPair(
      access: map['accessToken'] as String,
      refresh: map['refreshToken'] as String,
    );
  }

  final String access;
  final String refresh;
}

/// Where the session's tokens are kept between app launches.
abstract interface class TokenStore {
  Future<TokenPair?> read();
  Future<void> write(TokenPair pair);
  Future<void> clear();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _accessKey = 'accessToken';
  static const _refreshKey = 'refreshToken';

  @override
  Future<TokenPair?> read() async {
    final access = await _storage.read(key: _accessKey);
    final refresh = await _storage.read(key: _refreshKey);
    if (access == null || refresh == null) return null;
    return TokenPair(access: access, refresh: refresh);
  }

  @override
  Future<void> write(TokenPair pair) async {
    await _storage.write(key: _accessKey, value: pair.access);
    await _storage.write(key: _refreshKey, value: pair.refresh);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}

final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());
