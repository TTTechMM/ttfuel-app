import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import 'token_store.dart';

/// The signed-in owner or manager.
class CurrentUser {
  const CurrentUser({required this.name, required this.role});

  factory CurrentUser.fromJson(Map<String, Object?> json) => CurrentUser(
    name: json['name'] as String,
    role: json['role'] as String,
  );

  final String name;

  /// `owner` or `manager`.
  final String role;
}

/// The session: `null` when signed out.
class SessionController extends AsyncNotifier<CurrentUser?> {
  TokenStore get _tokens => ref.read(tokenStoreProvider);
  ApiClient get _api => ref.read(apiClientProvider);

  @override
  Future<CurrentUser?> build() async {
    final tokens = await _tokens.read();
    if (tokens == null) return null;
    return _loadMe();
  }

  /// Signs in with an email or phone exactly as typed.
  Future<void> signIn(String login, String password) async {
    final data =
        await _api.post('/auth/token', {'login': login, 'password': password})
            as Map<String, Object?>;
    await _tokens.write(
      TokenPair(
        access: data['accessToken'] as String,
        refresh: data['refreshToken'] as String,
      ),
    );
    state = AsyncData(await _loadMe());
  }

  /// Forgets the tokens on this phone. The API has no sign-out endpoint.
  Future<void> signOut() async {
    await _tokens.clear();
    state = const AsyncData(null);
  }

  Future<CurrentUser> _loadMe() async =>
      CurrentUser.fromJson(await _api.get('/auth/me') as Map<String, Object?>);
}

final sessionProvider = AsyncNotifierProvider<SessionController, CurrentUser?>(
  SessionController.new,
);
