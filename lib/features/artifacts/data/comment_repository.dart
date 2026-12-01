import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:heritage_lens/core/firebase/app_firebase.dart';
import 'package:heritage_lens/core/firebase/counted.dart';
import 'package:heritage_lens/core/firebase/firestore_collection.dart';
import 'package:heritage_lens/core/firebase/firestore_paths.dart';
import 'package:heritage_lens/features/artifacts/domain/comment.dart';

class CommentRepository {
  CommentRepository(this._firebase);

  final AppFirebase _firebase;

  FirestoreCollection<Comment> _comments(String artifactId) => _firebase.collection(
    FirestorePaths.comments(artifactId),
    fromJson: Comment.fromJson,
    toJson: (comment) => comment.toJson(),
  );

  Stream<List<Comment>> watch(String artifactId) =>
      _comments(artifactId).watchAll((query) => query.orderBy('createdAt'));

  Future<void> add(
    String artifactId, {
    required String authorId,
    required String authorName,
    required String text,
  }) {
    final comment = Comment(id: '', authorId: authorId, authorName: authorName, text: text);

    return _firebase.firestore.addCounted(
      _comments(artifactId).ref.doc(),
      {...comment.toJson(), 'createdAt': FieldValue.serverTimestamp()},
      _firebase.doc('${FirestorePaths.artifacts}/$artifactId'),
      'commentCount',
    );
  }
}
