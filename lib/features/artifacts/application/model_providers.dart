import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/storage/storage_providers.dart';
import 'package:heritage_lens/features/artifacts/application/artifact_providers.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact_asset.dart';

/// The public URL of an artifact's 3D model, or null when it has none.
final modelUrlProvider = FutureProvider.autoDispose.family<String?, String>((
  ref,
  artifactId,
) async {
  final assets = await ref.watch(artifactAssetsProvider(artifactId).future);
  final model = assets.where((asset) => asset.kind == AssetKind.model).firstOrNull;
  return ref.watch(publicFileUrlsProvider).urlFor(model?.path);
});

/// A local copy of that model for the 3D viewer.
final modelSourceProvider = FutureProvider.autoDispose.family<String?, String>((
  ref,
  artifactId,
) async {
  final url = await ref.watch(modelUrlProvider(artifactId).future);
  return ref.watch(modelCacheProvider).localUrl(url);
});
