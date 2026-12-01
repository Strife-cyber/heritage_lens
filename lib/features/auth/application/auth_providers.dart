import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:heritage_lens/core/config/env.dart';
import 'package:heritage_lens/core/firebase/app_firebase.dart';
import 'package:heritage_lens/features/auth/data/auth_service.dart';

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(
    auth: ref.watch(appFirebaseProvider).auth,
    googleSignIn: GoogleSignIn.instance,
    googleWebClientId: ref.watch(envProvider).googleWebClientId,
  ),
);

final currentUserProvider = StreamProvider<User?>(
  (ref) => ref.watch(appFirebaseProvider).userChanges,
);
