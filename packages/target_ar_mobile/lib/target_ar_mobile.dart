import 'package:flutter/services.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';

import 'src/ar_source_resolver.dart';
import 'src/conversions.dart';
import 'src/messages.g.dart';

/// The Android implementation of [TargetArPlatform].
///
/// Flutter calls [registerWith] automatically when an app that depends on
/// `target_ar` starts on Android.
class TargetArMobile extends TargetArPlatform {
  /// [hostApi] is the channel to the native side, [eventStream] opens the
  /// native event channel and [resolver] makes asset and URL sources local
  /// files; tests pass fakes for all three.
  TargetArMobile({
    ArHostApi? hostApi,
    Stream<PlatformEvent> Function()? eventStream,
    ArSourceResolver? resolver,
  }) : _hostApi = hostApi ?? ArHostApi(),
       _openEventStream = eventStream ?? events,
       _resolver = resolver ?? CachedSourceResolver();

  final ArHostApi _hostApi;
  final Stream<PlatformEvent> Function() _openEventStream;
  final ArSourceResolver _resolver;

  /// Every event from every view. Pigeon's event stream must be opened only
  /// once, so views share this broadcast stream and filter it.
  late final Stream<PlatformEvent> _allEvents = _openEventStream();

  /// Makes this class the active implementation.
  static void registerWith() {
    TargetArPlatform.instance = TargetArMobile();
  }

  @override
  Future<void> initialize({required String licenseKey}) {
    return _translatingErrors(() => _hostApi.initialize(licenseKey));
  }

  @override
  Future<ArViewHandle> createView(ArViewGeometry geometry) {
    return _translatingErrors(() async {
      final config = PlatformViewConfig(geometry: platformGeometryFromAr(geometry));
      return arViewHandleFromPlatform(await _hostApi.createView(config));
    });
  }

  @override
  Future<void> resizeView(int viewId, ArViewGeometry geometry) {
    return _translatingErrors(() => _hostApi.resizeView(viewId, platformGeometryFromAr(geometry)));
  }

  @override
  Future<void> setTargets(int viewId, List<ImageTarget> targets) {
    return _translatingErrors(() async {
      final specs = [for (final target in targets) await platformTargetFromAr(target, _resolver)];
      await _hostApi.setTargets(viewId, specs);
    });
  }

  @override
  Future<void> setContent(int viewId, String targetName, ArModel? model) {
    return _translatingErrors(() async {
      final spec = model == null ? null : await platformModelFromAr(model, _resolver);
      await _hostApi.setContent(viewId, targetName, spec);
    });
  }

  @override
  Future<void> adjustModel(int viewId, String targetName, ArModelDelta delta) {
    return _translatingErrors(
      () => _hostApi.adjustModel(viewId, targetName, platformModelDeltaFromAr(delta)),
    );
  }

  @override
  Future<void> resetModel(int viewId, String targetName) {
    return _translatingErrors(() => _hostApi.resetModel(viewId, targetName));
  }

  @override
  Future<void> setTorch(int viewId, bool on) {
    return _translatingErrors(() => _hostApi.setTorch(viewId, on));
  }

  @override
  Future<void> setFocusMode(int viewId, FocusMode mode) {
    return _translatingErrors(() => _hostApi.setFocusMode(viewId, platformFocusModeFromAr(mode)));
  }

  @override
  Future<void> hitTest(int viewId, double x, double y) {
    return _translatingErrors(() => _hostApi.hitTest(viewId, x, y));
  }

  @override
  Future<void> setPoseUpdates(int viewId, PoseUpdates mode) {
    return _translatingErrors(
      () => _hostApi.setPoseUpdates(viewId, platformPoseUpdatesFromAr(mode)),
    );
  }

  @override
  Future<void> disposeView(int viewId) {
    return _translatingErrors(() => _hostApi.disposeView(viewId));
  }

  @override
  Future<ArViewHandle> createModelViewer(int widthPixels, int heightPixels) {
    return _translatingErrors(() async {
      return arViewHandleFromPlatform(await _hostApi.createModelViewer(widthPixels, heightPixels));
    });
  }

  @override
  Future<void> resizeModelViewer(int viewerId, int widthPixels, int heightPixels) {
    return _translatingErrors(
      () => _hostApi.resizeModelViewer(viewerId, widthPixels, heightPixels),
    );
  }

  @override
  Future<void> loadViewerModel(int viewerId, ModelSource source) {
    return _translatingErrors(() async {
      await _hostApi.loadViewerModel(viewerId, await _resolver.resolveFile(source));
    });
  }

  @override
  Future<void> orbitModelViewer(
    int viewerId, {
    required double yaw,
    required double pitch,
    required double zoom,
  }) {
    return _translatingErrors(() => _hostApi.orbitModelViewer(viewerId, yaw, pitch, zoom));
  }

  @override
  Future<void> resetModelViewer(int viewerId) {
    return _translatingErrors(() => _hostApi.resetModelViewer(viewerId));
  }

  @override
  Future<void> disposeModelViewer(int viewerId) {
    return _translatingErrors(() => _hostApi.disposeModelViewer(viewerId));
  }

  @override
  Stream<ArEvent> viewEvents(int viewId) {
    return _allEvents.where((event) => viewIdOfEvent(event) == viewId).map(arEventFromPlatform);
  }

  /// Runs [call] and turns any native platform error into an [ArError], so
  /// callers never see a raw [PlatformException]. An [ArError] thrown by
  /// [call] itself (for example by the resolver) passes through unchanged.
  Future<T> _translatingErrors<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PlatformException catch (error) {
      throw ArError.fromPlatformCode(error.code, error.message);
    }
  }
}
