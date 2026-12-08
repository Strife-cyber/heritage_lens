import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:heritage_lens/features/auth/domain/auth_exception.dart';

class AuthService {
  AuthService({required this.auth, required this.googleSignIn, required this.googleWebClientId});

  final FirebaseAuth auth;
  final GoogleSignIn googleSignIn;
  final String googleWebClientId;

  Future<void>? _googleReady;

  User? get currentUser => auth.currentUser;

  Stream<User?> get authChanges => auth.authStateChanges();

  Future<void> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String displayName,
  }) => _guard('sign up', () async {
    final credential = await auth.createUserWithEmailAndPassword(email: email, password: password);
    await credential.user?.updateDisplayName(displayName);
    await credential.user?.reload();
  });

  Future<void> signInWithEmailAndPassword({required String email, required String password}) =>
      _guard('sign in', () async {
        await auth.signInWithEmailAndPassword(email: email, password: password);
      });

  Future<void> signInWithGoogle() => _guard('Google sign in', () async {
    // With no configured id, null lets the plugin read it from google-services.json;
    // an empty string would override that.
    await (_googleReady ??= googleSignIn.initialize(
      serverClientId: googleWebClientId.isEmpty ? null : googleWebClientId,
    ));
    final account = await googleSignIn.authenticate();
    final credential = GoogleAuthProvider.credential(idToken: account.authentication.idToken);
    await auth.signInWithCredential(credential);
  });

  Future<void> signOut() => _guard('sign out', () async {
    await auth.signOut();
    if (_googleReady != null) await googleSignIn.signOut();
  });

  Future<T> _guard<T>(String action, Future<T> Function() run) async {
    try {
      return await run();
    } catch (error, stackTrace) {
      if (error is GoogleSignInException || _googleReady != null) {
        _googleReady = null;
      }
      if (kDebugMode) {
        debugPrint('Failed to $action: $error\n$stackTrace');
      }
      throw AuthException.from(error);
    }
  }
}
