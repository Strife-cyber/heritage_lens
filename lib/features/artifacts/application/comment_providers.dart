import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/firebase/app_firebase.dart';
import 'package:heritage_lens/features/artifacts/data/comment_repository.dart';
import 'package:heritage_lens/features/artifacts/domain/comment.dart';

final commentRepositoryProvider = Provider<CommentRepository>(
  (ref) => CommentRepository(ref.watch(appFirebaseProvider)),
);

final commentsProvider = StreamProvider.autoDispose.family<List<Comment>, String>(
  (ref, artifactId) => ref.watch(commentRepositoryProvider).watch(artifactId),
);
