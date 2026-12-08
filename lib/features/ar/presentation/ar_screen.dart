import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/analytics/analytics.dart';
import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/navigation/app_routes.dart';
import 'package:heritage_lens/core/theme/app_text_styles.dart';
import 'package:heritage_lens/features/ar/application/ar_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:target_ar/target_ar.dart';

/// Shows an artifact's model on the printed Heritage Lens logo.
class ArScreen extends ConsumerWidget {
  const ArScreen({super.key, required this.artifactId});

  final String artifactId;

  static const _target = 'logo';

  /// The width the logo is expected to be printed or displayed at.
  static const _logoWidthMeters = 0.15;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          ref
              .watch(arSessionProvider(artifactId))
              .when(
                loading: () => const _Loading(),
                error: (error, _) => _Failure(error),
                data: (model) => ArView(
                  interactive: true,
                  targets: const [
                    ImageTarget.instant(
                      name: _target,
                      image: ArSource.asset('assets/images/logo_target.png'),
                      widthMeters: _logoWidthMeters,
                    ),
                  ],
                  content: {_target: ArModel(source: ArSource.url(model))},
                  loadingBuilder: (_) => const _Loading(),
                  errorBuilder: (_, error) => _Failure(error),
                ),
              ),
          const SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(padding: EdgeInsets.all(12), child: _BackButton()),
            ),
          ),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator(color: Colors.white));
}

class _Failure extends ConsumerStatefulWidget {
  const _Failure(this.error);

  final Object error;

  @override
  ConsumerState<_Failure> createState() => _FailureState();
}

class _FailureState extends ConsumerState<_Failure> {
  @override
  void initState() {
    super.initState();
    ref.read(analyticsProvider).event('ar_error', {'reason': '${widget.error.runtimeType}'});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final message = switch (widget.error) {
      CameraPermissionDenied() => l10n.arCameraDenied,
      DeviceNotSupported() => l10n.arDeviceUnsupported,
      _ => l10n.arFailed,
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 34),
        child: Text(message, style: AppText.bodyMW(), textAlign: TextAlign.center),
      ),
    );
  }
}

/// Styled like the expand button of the 3D viewer.
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.35),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        onTap: () => context.popOrGoToDiscover(),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(
            Icons.arrow_back,
            size: 22,
            color: Colors.white,
            semanticLabel: context.l10n.actionBack,
          ),
        ),
      ),
    );
  }
}
