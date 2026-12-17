import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/storage/storage_providers.dart';
import 'package:heritage_lens/features/artifacts/application/artifact_providers.dart';
import 'package:heritage_lens/features/artifacts/domain/artifact_asset.dart';
import 'package:target_ar/target_ar.dart';

/// The public URL of an artifact's 3D model, or null when it has none.
final modelUrlProvider = FutureProvider.autoDispose.family<String?, String>((
  ref,
  artifactId,
) async {
  final assets = await ref.watch(artifactAssetsProvider(artifactId).future);
  final model = assets.where((asset) => asset.kind == AssetKind.model).firstOrNull;
  return ref.watch(publicFileUrlsProvider).urlFor(model?.path);
});

/// A local copy of that model, shared by the 3D viewer and AR.
final modelSourceProvider = FutureProvider.autoDispose.family<String?, String>((
  ref,
  artifactId,
) async {
  final url = await ref.watch(modelUrlProvider(artifactId).future);
  return ref.watch(modelCacheProvider).localUrl(url);
});

/// What [modelSourceProvider] gave, for `target_ar`: the cache answers with a
/// `file:` URL, and a web address or an asset path work too.
ModelSource modelSourceFrom(String source) {
  final uri = Uri.parse(source);
  return switch (uri.scheme) {
    'file' => ModelSource.file(uri.toFilePath()),
    'http' || 'https' => ModelSource.url(uri),
    _ => ModelSource.asset(source),
  };
}
