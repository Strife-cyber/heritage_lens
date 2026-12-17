import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';

export 'package:target_ar_platform_interface/target_ar_platform_interface.dart'
    show
        ArAnimation,
        ArError,
        ArImageSource,
        ArModel,
        ArModelDelta,
        ArSource,
        ArTransform,
        AssetLoadError,
        AssetSource,
        CameraPermissionDenied,
        DatabaseImageTarget,
        DeviceNotSupported,
        EngineError,
        ErrorRaised,
        FileSource,
        FocusMode,
        FrameStats,
        ImageTarget,
        InstantImageTarget,
        LicenseError,
        ModelSource,
        NodeTapped,
        PoseUpdated,
        PoseUpdates,
        TargetEvent,
        TargetFound,
        TargetLimited,
        TargetLoadError,
        TargetLost,
        UrlSource;

export 'src/ar_controller.dart';
export 'src/ar_view.dart';
export 'src/model_view.dart';

/// Entry point of the target_ar plugin.
class TargetAr {
  TargetAr._();

  /// Starts the AR engine. Call once, before showing an `ArView`.
  ///
  /// [licenseKey] is the app developer's own Vuforia license key.
  ///
  /// Throws an [ArError] if the engine cannot start.
  static Future<void> initialize({required String licenseKey}) {
    return TargetArPlatform.instance.initialize(licenseKey: licenseKey);
  }
}
