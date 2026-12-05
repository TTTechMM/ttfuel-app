import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';

/// How long a Password Reset Link works, as the API sets it.
const passwordResetLinkMinutes = 60;

/// The API's password reset endpoints. Both are public.
class PasswordResetApi {
  const PasswordResetApi(this._api);

  final ApiClient _api;

  /// Asks for a Password Reset Link. The API answers the same whether or not
  /// [email] belongs to an owner.
  Future<void> requestLink(String email) => _api.post('/auth/password-reset', {
    'email': email.trim(),
  }, decode: (_) {});

  /// Sets [password] from the link's [token]. A refused link is a `Rejected`
  /// with an error on `token`.
  Future<void> confirm(String token, String password) => _api.post(
    '/auth/password-reset/confirm',
    {'token': token, 'password': password},
    decode: (_) {},
  );
}

final passwordResetApiProvider = Provider<PasswordResetApi>(
  (ref) => PasswordResetApi(ref.read(publicApiClientProvider)),
);
