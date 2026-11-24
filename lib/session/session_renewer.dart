import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../api/api_failure.dart';
import 'session.dart';
import 'token_store.dart';

/// Swaps the stored token pair for a fresh one with `POST /auth/refresh`.
///
/// Callers that ask while a renewal is in flight share it, so a burst of
/// expired requests costs one call. A refused renewal reports [_onRefused]
/// and throws [Unauthorized]; any other failure leaves the session alone.
/// If the person signs out or in while a renewal is in flight, its outcome
/// is dropped, so a stale renewal never touches a newer session.
class SessionRenewer {
  SessionRenewer(this._api, this._tokens, this._onRefused);

  /// Must not renew on `401` itself, or renewal would recurse.
  final ApiClient _api;
  final TokenStore _tokens;
  final void Function() _onRefused;
  Future<TokenPair>? _inFlight;

  /// Renews the stored pair. With [replacing], the access token a failed
  /// request was sent with: if the stored one already differs, someone else
  /// renewed since, and the stored pair is returned without a call.
  Future<TokenPair> renew({String? replacing}) async {
    if (_inFlight case final pending?) return pending;
    final current = await _tokens.read();
    if (_inFlight case final pending?) return pending;
    if (current == null) throw const Unauthorized(null);
    if (replacing != null && current.access != replacing) return current;
    return _inFlight = _refresh(current).whenComplete(() => _inFlight = null);
  }

  Future<TokenPair> _refresh(TokenPair current) async {
    final TokenPair renewed;
    try {
      renewed = await _api.post('/auth/refresh', {
        'refreshToken': current.refresh,
      }, decode: TokenPair.fromJson);
    } on Unauthorized {
      await _unlessReplaced(current, () async => _onRefused());
      rethrow;
    }
    await _unlessReplaced(current, () => _tokens.write(renewed));
    return renewed;
  }

  /// Runs [apply] only if the stored pair is still [current]; otherwise the
  /// session this renewal was for is gone, and that is a refusal for it.
  Future<void> _unlessReplaced(
    TokenPair current,
    Future<void> Function() apply,
  ) async {
    if ((await _tokens.read())?.refresh != current.refresh) {
      throw const Unauthorized(null);
    }
    await apply();
  }
}

final sessionRenewerProvider = Provider<SessionRenewer>(
  (ref) => SessionRenewer(
    ApiClient(bareDio(ref)),
    ref.watch(tokenStoreProvider),
    () => ref.read(sessionProvider.notifier).end(),
  ),
);
