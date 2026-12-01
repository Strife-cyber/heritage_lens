import 'package:flutter_3d_controller/flutter_3d_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/theme/app_theme.dart';
import 'package:heritage_lens/features/artifacts/application/model_providers.dart';
import 'package:material_ui/material_ui.dart';

class ModelViewer extends ConsumerWidget {
  const ModelViewer({
    super.key,
    required this.artifactId,
    required this.controller,
    required this.height,
    this.loadingColor,
  });

  final String artifactId;
  final Flutter3DController controller;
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
                  child: Flutter3DViewer(
                    src: source,
                    controller: controller,
                    enableTouch: true,
                    activeGestureInterceptor: true,
                    progressBarColor: AppTheme.grey,
                  ),
                ),
        );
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
