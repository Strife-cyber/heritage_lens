import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:heritage_lens/core/l10n/l10n.dart';

enum AuthFailure {
  googleCanceled,
  googleFailed,
  invalidEmail,
  userDisabled,
  wrongCredentials,
  emailInUse,
  weakPassword,
  network,
  tooManyRequests,
  unknown,
}

class AuthException implements Exception {
  const AuthException(this.failure, [this.cause]);

  factory AuthException.from(Object error) => switch (error) {
    AuthException() => error,
    GoogleSignInException(code: GoogleSignInExceptionCode.canceled) => AuthException(
      AuthFailure.googleCanceled,
      error,
    ),
    GoogleSignInException() => AuthException(AuthFailure.googleFailed, error),
    FirebaseAuthException(:final code) => AuthException(_failureFor(code), error),
    _ => AuthException(AuthFailure.unknown, error),
  };

  final AuthFailure failure;
  final Object? cause;

  String message(AppLocalizations l10n) => switch (failure) {
    AuthFailure.googleCanceled => l10n.authGoogleCanceled,
    AuthFailure.googleFailed => l10n.authGoogleFailed,
    AuthFailure.invalidEmail => l10n.validationEmailInvalid,
    AuthFailure.userDisabled => l10n.authUserDisabled,
    AuthFailure.wrongCredentials => l10n.authWrongCredentials,
    AuthFailure.emailInUse => l10n.authEmailInUse,
    AuthFailure.weakPassword => l10n.authWeakPassword,
    AuthFailure.network => l10n.authNetwork,
    AuthFailure.tooManyRequests => l10n.authTooManyRequests,
    AuthFailure.unknown => l10n.errorGeneric,
  };

  static AuthFailure _failureFor(String code) => switch (code) {
    'invalid-email' => AuthFailure.invalidEmail,
    'user-disabled' => AuthFailure.userDisabled,
    'user-not-found' || 'wrong-password' || 'invalid-credential' => AuthFailure.wrongCredentials,
    'email-already-in-use' => AuthFailure.emailInUse,
    'weak-password' => AuthFailure.weakPassword,
    'network-request-failed' => AuthFailure.network,
    'too-many-requests' => AuthFailure.tooManyRequests,
    _ => AuthFailure.unknown,
  };

  @override
  String toString() => 'AuthException(${failure.name}): $cause';
}
