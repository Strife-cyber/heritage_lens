import 'package:heritage_lens/core/l10n/l10n.dart';

/// Form validators with localized messages.
class AuthValidators {
  const AuthValidators(this.l10n);

  final AppLocalizations l10n;

  static final RegExp _email = RegExp(
    r'^[a-zA-Z0-9]+([._%+-]?[a-zA-Z0-9]+)*@[a-zA-Z0-9]+([.-]?[a-zA-Z0-9]+)*\.[a-zA-Z]{2,}$',
  );

  static const minPasswordLength = 8;

  String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return l10n.validationEmailRequired;
    // Bounds the backtracking of the pattern on pasted text.
    if (email.length > 254 || !_email.hasMatch(email)) return l10n.validationEmailInvalid;
    return null;
  }

  String? password(String? value) {
    final password = value?.trim() ?? '';
    if (password.isEmpty) return l10n.validationPasswordRequired;
    if (password.length < minPasswordLength) return l10n.validationPasswordShort;
    return null;
  }

  String? username(String? value) =>
      (value?.trim() ?? '').isEmpty ? l10n.validationUsernameRequired : null;
}
