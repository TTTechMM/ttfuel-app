import '../../l10n/l10n.dart';

/// The fewest characters a new password may have, as the API requires.
/// Counted as typed, like the API and Admin Panel: no trimming.
const passwordMinLength = 8;

/// The errors in a new password and its confirmation, checked before
/// anything is sent, keyed by [passwordKey] and [confirmationKey] so they
/// show under the same fields as the API's errors. Empty when both pass.
///
/// A blank password passes: whether one is required is the form's call (an
/// edit keeps the current password when blank). The confirmation's only
/// rule is that it equals the password.
Map<String, String> newPasswordErrors(
  L10n l10n, {
  required String password,
  required String confirmation,
  required String passwordKey,
  required String confirmationKey,
}) => {
  if (password.isNotEmpty && password.runes.length < passwordMinLength)
    passwordKey: l10n.passwordTooShort(passwordMinLength),
  if (confirmation != password) confirmationKey: l10n.passwordsDiffer,
};
