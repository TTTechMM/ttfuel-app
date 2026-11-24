import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import 'token_store.dart';

/// Which of the two signed-in roles a person has.
enum Role {
  owner('Owner'),
  manager('Manager');

  const Role(this.label);

  final String label;

  static Role fromApi(Object? value) => values.firstWhere(
    (r) => r.name == value,
    orElse: () => throw TypeError(),
  );
}

/// The signed-in owner or manager.
class CurrentUser {
  const CurrentUser({required this.name, required this.role});

  factory CurrentUser.fromJson(Object? json) {
    final map = json as Map<String, Object?>;
    return CurrentUser(
      name: map['name'] as String,
      role: Role.fromApi(map['role']),
    );
  }

  final String name;

  final Role role;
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
    final pair = await _api.post('/auth/token', {
      'login': login,
      'password': password,
    }, decode: TokenPair.fromJson);
    await _tokens.write(pair);
    try {
      state = AsyncData(await _loadMe());
    } on Object {
      await _tokens.clear();
      rethrow;
    }
  }

  /// Forgets the tokens on this phone. The API has no sign-out endpoint.
  Future<void> signOut() async {
    await _tokens.clear();
    state = const AsyncData(null);
  }

  Future<CurrentUser> _loadMe() =>
      _api.get('/auth/me', decode: CurrentUser.fromJson);
}

final sessionProvider = AsyncNotifierProvider<SessionController, CurrentUser?>(
  SessionController.new,
);
