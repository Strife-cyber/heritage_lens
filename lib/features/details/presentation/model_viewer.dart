import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/features/artifacts/application/model_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:target_ar/target_ar.dart';

class ModelViewer extends ConsumerWidget {
  const ModelViewer({super.key, required this.artifactId, required this.height, this.loadingColor});

  final String artifactId;
  final double height;
  final Color? loadingColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(modelSourceProvider(artifactId))
        .when(
          loading: () => Center(child: CircularProgressIndicator(color: loadingColor)),
          error: (error, stackTrace) => const _Unavailable(),
          data: (source) => source == null || source.trim().isEmpty
              ? const _Unavailable()
              : SizedBox(
                  height: height,
                  width: double.infinity,
                  child: ModelView(
                    source: _modelSource(source),
                    loadingBuilder: (_) =>
                        Center(child: CircularProgressIndicator(color: loadingColor)),
                    errorBuilder: (_, _) => const _Unavailable(),
                  ),
                ),
        );
  }

  /// The cache gives a `file:` URL, or else a web address or an asset path.
  ModelSource _modelSource(String source) {
    final uri = Uri.parse(source);
    return switch (uri.scheme) {
      'file' => ModelSource.file(uri.toFilePath()),
      'http' || 'https' => ModelSource.url(uri),
      _ => ModelSource.asset(source),
    };
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey[200],
      child: Center(
        child: Text(
          context.l10n.modelUnavailable,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
