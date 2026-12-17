import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'ar_content.dart';
import 'ar_event.dart';
import 'ar_model_delta.dart';
import 'ar_source.dart';
import 'ar_view_types.dart';

/// The contract every platform implementation of `target_ar` must follow.
///
/// The app-facing package talks only to [instance]. An implementation, for
/// example `target_ar_mobile`, registers itself by assigning [instance].
///
/// Every method that fails reports an `ArError`.
abstract class TargetArPlatform extends PlatformInterface {
  TargetArPlatform() : super(token: _token);

  static final Object _token = Object();

  static TargetArPlatform? _instance;

  /// The registered implementation.
  static TargetArPlatform get instance {
    final registered = _instance;
    if (registered == null) {
      throw StateError('No implementation of TargetArPlatform is registered.');
    }
    return registered;
  }

  static set instance(TargetArPlatform implementation) {
    PlatformInterface.verify(implementation, _token);
    _instance = implementation;
  }

  /// Starts the AR engine with the developer's Vuforia license key.
  Future<void> initialize({required String licenseKey}) {
    throw UnimplementedError('initialize() has not been implemented.');
  }

  /// Creates a view and the texture its picture is drawn into.
  Future<ArViewHandle> createView(ArViewGeometry geometry) {
    throw UnimplementedError('createView() has not been implemented.');
  }

  /// Tells the platform that a view changed size or rotation.
  Future<void> resizeView(int viewId, ArViewGeometry geometry) {
    throw UnimplementedError('resizeView() has not been implemented.');
  }

  /// Replaces the set of targets a view tracks.
  Future<void> setTargets(int viewId, List<ImageTarget> targets) {
    throw UnimplementedError('setTargets() has not been implemented.');
  }

  /// Shows [model] on the target called [targetName], or removes the model
  /// when [model] is null.
  Future<void> setContent(int viewId, String targetName, ArModel? model) {
    throw UnimplementedError('setContent() has not been implemented.');
  }

  /// Applies one touch step ([delta]) to the model shown on the target called
  /// [targetName]. Steps come many times a second; one for a model that is not
  /// shown is dropped.
  Future<void> adjustModel(int viewId, String targetName, ArModelDelta delta) {
    throw UnimplementedError('adjustModel() has not been implemented.');
  }

  /// Puts the model shown on [targetName] back at the offset it was given by
  /// [setContent], undoing every touch step.
  Future<void> resetModel(int viewId, String targetName) {
    throw UnimplementedError('resetModel() has not been implemented.');
  }

  Future<void> setTorch(int viewId, bool on) {
    throw UnimplementedError('setTorch() has not been implemented.');
  }

  Future<void> setFocusMode(int viewId, FocusMode mode) {
    throw UnimplementedError('setFocusMode() has not been implemented.');
  }

  /// Asks which model is under the point ([x], [y]), in view pixels. The answer
  /// arrives as a `NodeTapped` event.
  Future<void> hitTest(int viewId, double x, double y) {
    throw UnimplementedError('hitTest() has not been implemented.');
  }

  Future<void> setPoseUpdates(int viewId, PoseUpdates mode) {
    throw UnimplementedError('setPoseUpdates() has not been implemented.');
  }

  /// Releases a view and its texture.
  Future<void> disposeView(int viewId) {
    throw UnimplementedError('disposeView() has not been implemented.');
  }

  /// Creates a 3D viewer (no camera) and the texture it draws into. The
  /// handle's `viewId` names the viewer in the methods below.
  Future<ArViewHandle> createModelViewer(int widthPixels, int heightPixels) {
    throw UnimplementedError('createModelViewer() has not been implemented.');
  }

  Future<void> resizeModelViewer(int viewerId, int widthPixels, int heightPixels) {
    throw UnimplementedError('resizeModelViewer() has not been implemented.');
  }

  /// Shows [source] in a viewer; completes once it is on screen.
  Future<void> loadViewerModel(int viewerId, ModelSource source) {
    throw UnimplementedError('loadViewerModel() has not been implemented.');
  }

  /// Turns a viewer's camera around the model (radians) and zooms (a factor).
  Future<void> orbitModelViewer(
    int viewerId, {
    required double yaw,
    required double pitch,
    required double zoom,
  }) {
    throw UnimplementedError('orbitModelViewer() has not been implemented.');
  }

  Future<void> resetModelViewer(int viewerId) {
    throw UnimplementedError('resetModelViewer() has not been implemented.');
  }

  Future<void> disposeModelViewer(int viewerId) {
    throw UnimplementedError('disposeModelViewer() has not been implemented.');
  }

  /// The events of one view: targets found and lost, poses, taps, errors.
  ///
  /// The stream never completes on its own and does not replay past events.
  Stream<ArEvent> viewEvents(int viewId) {
    throw UnimplementedError('viewEvents() has not been implemented.');
  }
}
