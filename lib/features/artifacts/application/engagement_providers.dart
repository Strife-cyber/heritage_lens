import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/firebase/app_firebase.dart';
import 'package:heritage_lens/features/artifacts/application/artifact_providers.dart';
import 'package:heritage_lens/features/artifacts/data/engagement_repository.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact.dart';
import 'package:heritage_lens/features/auth/application/auth_providers.dart';

final engagementRepositoryProvider = Provider<EngagementRepository>(
  (ref) => EngagementRepository(ref.watch(appFirebaseProvider)),
);

final isLikedProvider = StreamProvider.autoDispose.family<bool, String>((ref, artifactId) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null) return Stream.value(false);
  return ref.watch(engagementRepositoryProvider).watchLiked(artifactId, user.uid);
});

final favoriteIdsProvider = StreamProvider.autoDispose<Set<String>>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null) return Stream.value(const {});
  return ref.watch(engagementRepositoryProvider).watchFavoriteIds(user.uid);
});

final favoriteArtifactsProvider = FutureProvider.autoDispose<List<Artifact>>((ref) async {
  final ids = await ref.watch(favoriteIdsProvider.future);
  return ref.watch(artifactRepositoryProvider).getMany(ids);
});
