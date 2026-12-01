import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:heritage_lens/core/firebase/app_firebase.dart';
import 'package:heritage_lens/core/firebase/counted.dart';
import 'package:heritage_lens/core/firebase/firestore_paths.dart';

class EngagementRepository {
  EngagementRepository(this._firebase);

  final AppFirebase _firebase;

  DocumentReference<Map<String, dynamic>> _artifact(String artifactId) =>
      _firebase.doc('${FirestorePaths.artifacts}/$artifactId');

  DocumentReference<Map<String, dynamic>> _like(String artifactId, String uid) =>
      _firebase.doc('${FirestorePaths.likes(artifactId)}/$uid');

  DocumentReference<Map<String, dynamic>> _favorite(String artifactId, String uid) =>
      _firebase.doc('${FirestorePaths.favorites(uid)}/$artifactId');

  Stream<bool> watchLiked(String artifactId, String uid) =>
      _like(artifactId, uid).snapshots().map((doc) => doc.exists);

  Future<bool> toggleLike(String artifactId, String uid) => _firebase.firestore.toggleCounted(
    _like(artifactId, uid),
    {'createdAt': FieldValue.serverTimestamp()},
    _artifact(artifactId),
    'likeCount',
  );

  Stream<Set<String>> watchFavoriteIds(String uid) => _firebase.firestore
      .collection(FirestorePaths.favorites(uid))
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());

  Future<bool> toggleFavorite(String artifactId, String uid) async {
    final reference = _favorite(artifactId, uid);
    final exists = (await reference.get()).exists;
    if (exists) {
      await reference.delete();
    } else {
      await reference.set({'createdAt': FieldValue.serverTimestamp()});
    }
    return !exists;
  }
}
