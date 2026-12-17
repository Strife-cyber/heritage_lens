import 'package:pigeon/pigeon.dart';

/// The channel between Dart and native code in `target_ar_mobile`.
///
/// Everything here is an implementation detail of this package: the public
/// types (errors, transforms, models) live in `target_ar_platform_interface`
/// and are converted to and from these `Platform...` messages.
///
/// Rules every native implementation must follow:
///  * Host calls arrive on Android's main thread. Anything slow (engine start,
///    loading) must run elsewhere and finish through the callback.
///  * An `@asyncCallback` method calls its callback exactly once, on success
///    and on every failure path.
///  * Failures are a platform error whose code is one of `ArErrorCode`
///    (license, deviceUnsupported, cameraPermission, targetLoad, assetLoad,
///    engine).
///  * Sizes are physical pixels. Distances are meters. Rotations are unit
///    quaternions (x, y, z, w).
///  * Files are always local paths: Dart resolves assets and URLs first.
@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    dartPackageName: 'target_ar_mobile',
    kotlinOut: 'android/src/main/kotlin/org/strifecyber/target_ar_mobile/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'org.strifecyber.target_ar_mobile'),
  ),
)
// ---------------------------------------------------------------------------
// Data
// ---------------------------------------------------------------------------
/// How the camera focuses (mirrors Vuforia's camera focus modes).
enum PlatformFocusMode { triggerAuto, continuousAuto, infinity, macro, fixed }

/// How often native sends target poses to Dart.
enum PlatformPoseUpdates { off, throttled, everyFrame }

/// The size and orientation of the view the AR picture is drawn into.
class PlatformViewGeometry {
  PlatformViewGeometry({
    required this.widthPixels,
    required this.heightPixels,
    required this.pixelRatio,
    required this.rotationDegrees,
  });

  /// Physical pixels, not logical pixels.
  int widthPixels;
  int heightPixels;

  /// Physical pixels per logical pixel.
  double pixelRatio;

  /// Display rotation: 0, 90, 180 or 270.
  int rotationDegrees;
}

/// What `createView` needs to start a view.
class PlatformViewConfig {
  PlatformViewConfig({required this.geometry});

  PlatformViewGeometry geometry;
}

/// What `createView` returns: the view's id, and the id of the Flutter texture
/// the AR picture is drawn into (shown with a `Texture` widget).
class PlatformViewHandle {
  PlatformViewHandle({required this.viewId, required this.textureId});

  int viewId;
  int textureId;
}

/// A target to track. Targets are addressed by their `name` everywhere.
///
/// Pigeon does not allow fields on a sealed class, so each kind of target
/// declares its own `name`.
sealed class PlatformTargetSpec {}

/// A target from a Vuforia database: [databasePath] is the `.xml` file; the
/// `.dat` file sits next to it.
class PlatformDatabaseTarget extends PlatformTargetSpec {
  PlatformDatabaseTarget({required this.name, required this.databasePath});

  String name;
  String databasePath;
}

/// A target made at runtime from an image file.
class PlatformInstantTarget extends PlatformTargetSpec {
  PlatformInstantTarget({required this.name, required this.imagePath, required this.widthMeters});

  String name;
  String imagePath;
  double widthMeters;
}

/// Where a model sits relative to its target, in the target's space.
class PlatformTransform {
  PlatformTransform({
    required this.translationX,
    required this.translationY,
    required this.translationZ,
    required this.rotationX,
    required this.rotationY,
    required this.rotationZ,
    required this.rotationW,
    required this.scale,
  });

  double translationX;
  double translationY;
  double translationZ;

  /// Unit quaternion.
  double rotationX;
  double rotationY;
  double rotationZ;
  double rotationW;

  /// Uniform scale.
  double scale;
}

/// A glTF animation to play.
class PlatformAnimation {
  PlatformAnimation({required this.index, required this.loop});

  int index;
  bool loop;
}

/// A model to show on a target.
class PlatformModelSpec {
  PlatformModelSpec({required this.filePath, required this.transform, this.animation});

  /// A local `.glb` file.
  String filePath;
  PlatformTransform transform;
  PlatformAnimation? animation;
}

/// One touch step on a shown model. Native keeps the model's current offset and
/// applies the steps in this order: scale, turn, move.
class PlatformModelDelta {
  PlatformModelDelta({
    required this.scaleBy,
    required this.rotateByRadians,
    required this.moveXPixels,
    required this.moveYPixels,
  });

  /// Multiplies the model's scale (1 changes nothing). Native keeps the result
  /// between 0.1 and 10 times the scale the app declared.
  double scaleBy;

  /// Turns the model about the target's up axis, in place; positive is counter-
  /// clockwise seen from above (0 changes nothing).
  double rotateByRadians;

  /// How far the model moves on screen, in view pixels (+X right, +Y down).
  /// Native slides it in the plane parallel to the target so it follows the
  /// finger.
  double moveXPixels;
  double moveYPixels;
}

// ---------------------------------------------------------------------------
// Commands: Dart to native
// ---------------------------------------------------------------------------

@HostApi()
abstract class ArHostApi {
  /// Starts the engine. Call once, before the first view.
  @asyncCallback
  void initialize(String licenseKey);

  /// Creates a view and the texture it draws into.
  @asyncCallback
  PlatformViewHandle createView(PlatformViewConfig config);

  /// Tells native the view changed size or rotation.
  void resizeView(int viewId, PlatformViewGeometry geometry);

  /// Replaces the set of targets being tracked.
  @asyncCallback
  void setTargets(int viewId, List<PlatformTargetSpec> targets);

  /// Shows [model] on the target called [targetName], or removes the model
  /// when [model] is null.
  @asyncCallback
  void setContent(int viewId, String targetName, PlatformModelSpec? model);

  /// Applies one touch step to the model shown on the target called
  /// [targetName]. It comes many times a second, so it has no callback: a step
  /// for a model that is not there is dropped.
  void adjustModel(int viewId, String targetName, PlatformModelDelta delta);

  /// Puts the model shown on [targetName] back at the offset it was given by
  /// `setContent`.
  void resetModel(int viewId, String targetName);

  void setTorch(int viewId, bool on);

  void setFocusMode(int viewId, PlatformFocusMode mode);

  /// Asks which model is under the point ([x], [y]), in view pixels. The answer
  /// arrives later as a node-tapped event.
  void hitTest(int viewId, double x, double y);

  void setPoseUpdates(int viewId, PlatformPoseUpdates mode);

  /// Releases the view and its texture.
  @asyncCallback
  void disposeView(int viewId);

  // The 3D viewer: no camera, no license key.

  /// Creates a viewer and the texture it draws into.
  PlatformViewHandle createModelViewer(int widthPixels, int heightPixels);

  void resizeModelViewer(int viewerId, int widthPixels, int heightPixels);

  /// Shows the GLB at [path]; answers once it is on screen.
  @asyncCallback
  void loadViewerModel(int viewerId, String path);

  /// Turns the camera around the model (radians) and zooms it (a factor).
  void orbitModelViewer(int viewerId, double yaw, double pitch, double zoom);

  void resetModelViewer(int viewerId);

  void disposeModelViewer(int viewerId);
}

// ---------------------------------------------------------------------------
// Events: native to Dart
// ---------------------------------------------------------------------------

/// Whether a target is currently tracked.
enum PlatformTargetStatus { found, limited, lost }

/// Something that happened in a view. Pigeon does not allow fields on a sealed
/// class, so every event carries its own `viewId`.
sealed class PlatformEvent {}

/// A target was found, lost, or is tracked with reduced quality.
class PlatformTargetStatusChanged extends PlatformEvent {
  PlatformTargetStatusChanged({
    required this.viewId,
    required this.targetName,
    required this.status,
  });

  int viewId;
  String targetName;
  PlatformTargetStatus status;
}

/// The pose of a tracked target, in camera space. Sent only when pose updates
/// are on (see `setPoseUpdates`).
class PlatformPoseUpdated extends PlatformEvent {
  PlatformPoseUpdated({required this.viewId, required this.targetName, required this.pose});

  int viewId;
  String targetName;
  PlatformTransform pose;
}

/// The user tapped a model (the answer to `hitTest`).
class PlatformNodeTapped extends PlatformEvent {
  PlatformNodeTapped({required this.viewId, required this.targetName, required this.nodeName});

  int viewId;
  String targetName;
  String nodeName;
}

/// Something failed after a command had already succeeded.
class PlatformErrorRaised extends PlatformEvent {
  PlatformErrorRaised({required this.viewId, required this.code, required this.message});

  int viewId;

  /// One of `ArErrorCode`.
  String code;
  String message;
}

/// Rendering statistics, for diagnostics.
class PlatformFrameStats extends PlatformEvent {
  PlatformFrameStats({
    required this.viewId,
    required this.framesPerSecond,
    required this.frameTimeMilliseconds,
  });

  int viewId;
  double framesPerSecond;
  double frameTimeMilliseconds;
}

@EventChannelApi()
abstract class ArEventApi {
  /// Every event from every view. Dart filters by `viewId`.
  PlatformEvent events();
}
