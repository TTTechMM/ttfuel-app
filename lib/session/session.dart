import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../api/api_failure.dart';
import 'session_renewer.dart';
import 'token_store.dart';

/// Which of the two signed-in roles a person has.
enum Role {
  owner,
  manager;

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
  SessionRenewer get _renewer => ref.read(sessionRenewerProvider);

  /// Renews on launch, so each use issues a fresh 30-day refresh token.
  @override
  Future<CurrentUser?> build() async {
    final tokens = await _tokens.read();
    if (tokens == null) return null;
    try {
      await _renewer.renew();
      return await _loadMe();
    } on Unauthorized {
      // Refused, or refused even with fresh tokens: the session is over.
      await end();
      return null;
    }
  }

  /// Signs in with an email or phone exactly as typed.
  Future<void> signIn(String login, String password) async {
    final pair = await _api.post('/auth/token', {
      'login': login,
      'password': password,
    }, decode: TokenPair.fromJson);
    await _tokens.write(pair);
    ref.read(sessionEndedProvider.notifier).clear();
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
    ref.read(sessionEndedProvider.notifier).clear();
    state = const AsyncData(null);
  }

  /// Shows [user] as the signed-in person after they edited their profile.
  void profileChanged(CurrentUser user) {
    if (state.value != null) state = AsyncData(user);
  }

  /// Changes the password. The API signs out every other device and hands
  /// back a fresh token pair, which is stored so this phone stays signed in.
  Future<void> changePassword(String current, String next) async {
    final pair = await _api.patch('/auth/me/password', {
      'currentPassword': current,
      'newPassword': next,
    }, decode: TokenPair.fromJson);
    await _tokens.write(pair);
  }

  /// Renews a signed-in session, as on each return to the app. A refusal
  /// ends the session; any other failure (no connection) is left for the
  /// next request to retry.
  Future<void> renew() async {
    if (state.value == null) return;
    try {
      await _renewer.renew();
    } on ApiFailure {
      // Refused: the renewer has already ended the session.
    }
  }

  /// The API refused to renew the session. Signs out and leaves a note for
  /// the sign-in screen.
  Future<void> end() async {
    await _tokens.clear();
    ref.read(sessionEndedProvider.notifier).mark();
    if (state.value != null) state = const AsyncData(null);
  }

  Future<CurrentUser> _loadMe() =>
      _api.get('/auth/me', decode: CurrentUser.fromJson);
}

final sessionProvider = AsyncNotifierProvider<SessionController, CurrentUser?>(
  SessionController.new,
);

/// Whether the last session ended because the API refused to renew it
/// (expired after 30 days unused, a password change, or an inactive or
/// deleted user), rather than by signing out.
class SessionEnded extends Notifier<bool> {
  @override
  bool build() => false;

  void mark() => state = true;

  void clear() => state = false;
}

final sessionEndedProvider = NotifierProvider<SessionEnded, bool>(
  SessionEnded.new,
);
