import '../../l10n/l10n.dart';

/// The fewest characters a new password may have, as the API requires.
/// Counted as typed, like the API and Admin Panel: no trimming.
const passwordMinLength = 8;

/// A typed password shorter than [passwordMinLength]. Blank passes: whether
/// a password is required is the form's call (an edit keeps it when blank).
String? passwordTooShort(L10n l10n, String? text) {
  final typed = text ?? '';
  return typed.isNotEmpty && typed.runes.length < passwordMinLength
      ? l10n.passwordTooShort
      : null;
}

/// The confirmation's only rule: it equals [password]. Both blank passes.
String? passwordsDiffer(L10n l10n, String password, String? confirmation) =>
    (confirmation ?? '') == password ? null : l10n.passwordsDiffer;
