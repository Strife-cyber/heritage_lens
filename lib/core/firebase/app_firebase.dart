import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/firebase/firestore_collection.dart';

final appFirebaseProvider = Provider<AppFirebase>((ref) => AppFirebase());

/// Single entry point to Firebase. Repositories depend on this class, never on
/// `FirebaseFirestore.instance` / `FirebaseAuth.instance`.
class AppFirebase {
  AppFirebase({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : firestore = firestore ?? FirebaseFirestore.instance,
      auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore firestore;
  final FirebaseAuth auth;

  User? get currentUser => auth.currentUser;

  /// Current user id. Throws a [StateError] when signed out.
  String get uid {
    final user = currentUser;
    if (user == null) throw StateError('No user is signed in.');
    return user.uid;
  }

  Stream<User?> get authChanges => auth.authStateChanges();

  Stream<User?> get userChanges => auth.userChanges();

  FirestoreCollection<T> collection<T>(
    String path, {
    required FromJson<T> fromJson,
    required ToJson<T> toJson,
  }) => FirestoreCollection<T>(firestore.collection(path), fromJson: fromJson, toJson: toJson);

  DocumentReference<Map<String, dynamic>> doc(String path) => firestore.doc(path);
}
