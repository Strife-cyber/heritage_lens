import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/firebase/app_firebase.dart';
import 'package:heritage_lens/features/artifacts/data/artifact_repository.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact_asset.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact_text.dart';
import 'package:heritage_lens/features/auth/application/auth_providers.dart';

final artifactRepositoryProvider = Provider<ArtifactRepository>(
  (ref) => ArtifactRepository(ref.watch(appFirebaseProvider)),
);

final latestArtifactsProvider = FutureProvider.autoDispose<List<Artifact>>(
  (ref) => ref.watch(artifactRepositoryProvider).latest(),
  // Show the failure at once; the feed is retried by pulling to refresh.
  retry: (_, _) => null,
);

final ownedArtifactsProvider = FutureProvider.autoDispose<List<Artifact>>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null) return const [];
  return ref.watch(artifactRepositoryProvider).ownedBy(user.uid);
});

final artifactProvider = StreamProvider.autoDispose.family<Artifact?, String>(
  (ref, id) => ref.watch(artifactRepositoryProvider).watch(id),
);

final artifactTextProvider = StreamProvider.autoDispose
    .family<ArtifactText?, ({String artifactId, String language})>(
      (ref, key) => ref.watch(artifactRepositoryProvider).watchText(key.artifactId, key.language),
    );

final artifactAssetsProvider = StreamProvider.autoDispose.family<List<ArtifactAsset>, String>(
  (ref, artifactId) => ref.watch(artifactRepositoryProvider).watchAssets(artifactId),
);
