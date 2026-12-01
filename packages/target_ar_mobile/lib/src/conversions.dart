import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';
import 'package:vector_math/vector_math_64.dart';

import 'ar_source_resolver.dart';
import 'messages.g.dart';

/// Converts between the public types of `target_ar_platform_interface` and the
/// `Platform...` messages sent over the native channel.

ArTransform arTransformFromPlatform(PlatformTransform transform) {
  return ArTransform(
    translation: Vector3(transform.translationX, transform.translationY, transform.translationZ),
    rotation: Quaternion(
      transform.rotationX,
      transform.rotationY,
      transform.rotationZ,
      transform.rotationW,
    ),
    scale: transform.scale,
  );
}

PlatformTransform platformTransformFromAr(ArTransform transform) {
  return PlatformTransform(
    translationX: transform.translation.x,
    translationY: transform.translation.y,
    translationZ: transform.translation.z,
    rotationX: transform.rotation.x,
    rotationY: transform.rotation.y,
    rotationZ: transform.rotation.z,
    rotationW: transform.rotation.w,
    scale: transform.scale,
  );
}

PlatformModelDelta platformModelDeltaFromAr(ArModelDelta delta) {
  return PlatformModelDelta(
    scaleBy: delta.scaleBy,
    rotateByRadians: delta.rotateByRadians,
    moveXPixels: delta.moveXPixels,
    moveYPixels: delta.moveYPixels,
  );
}

PlatformViewGeometry platformGeometryFromAr(ArViewGeometry geometry) {
  return PlatformViewGeometry(
    widthPixels: geometry.widthPixels,
    heightPixels: geometry.heightPixels,
    pixelRatio: geometry.pixelRatio,
    rotationDegrees: geometry.rotationDegrees,
  );
}

ArViewHandle arViewHandleFromPlatform(PlatformViewHandle handle) {
  return ArViewHandle(viewId: handle.viewId, textureId: handle.textureId);
}

PlatformFocusMode platformFocusModeFromAr(FocusMode mode) {
  return switch (mode) {
    FocusMode.triggerAuto => PlatformFocusMode.triggerAuto,
    FocusMode.continuousAuto => PlatformFocusMode.continuousAuto,
    FocusMode.infinity => PlatformFocusMode.infinity,
    FocusMode.macro => PlatformFocusMode.macro,
    FocusMode.fixed => PlatformFocusMode.fixed,
  };
}

PlatformPoseUpdates platformPoseUpdatesFromAr(PoseUpdates mode) {
  return switch (mode) {
    PoseUpdates.off => PlatformPoseUpdates.off,
    PoseUpdates.throttled => PlatformPoseUpdates.throttled,
    PoseUpdates.everyFrame => PlatformPoseUpdates.everyFrame,
  };
}

/// Makes the target's files local, then describes it for native code.
Future<PlatformTargetSpec> platformTargetFromAr(
  ImageTarget target,
  ArSourceResolver resolver,
) async {
  return switch (target) {
    DatabaseImageTarget() => PlatformDatabaseTarget(
      name: target.name,
      databasePath: await resolver.resolveTargetDatabase(target.database),
    ),
    InstantImageTarget() => PlatformInstantTarget(
      name: target.name,
      imagePath: await resolver.resolveFile(target.image),
      widthMeters: target.widthMeters,
    ),
  };
}

/// Makes the model's file local, then describes it for native code.
Future<PlatformModelSpec> platformModelFromAr(ArModel model, ArSourceResolver resolver) async {
  final animation = model.animation;
  return PlatformModelSpec(
    filePath: await resolver.resolveFile(model.source),
    transform: platformTransformFromAr(model.transform),
    animation: animation == null
        ? null
        : PlatformAnimation(index: animation.index, loop: animation.loop),
  );
}

/// The view an event belongs to.
int viewIdOfEvent(PlatformEvent event) {
  return switch (event) {
    PlatformTargetStatusChanged() => event.viewId,
    PlatformPoseUpdated() => event.viewId,
    PlatformNodeTapped() => event.viewId,
    PlatformErrorRaised() => event.viewId,
    PlatformFrameStats() => event.viewId,
  };
}

ArEvent arEventFromPlatform(PlatformEvent event) {
  return switch (event) {
    PlatformTargetStatusChanged() => switch (event.status) {
      PlatformTargetStatus.found => TargetFound(event.targetName),
      PlatformTargetStatus.limited => TargetLimited(event.targetName),
      PlatformTargetStatus.lost => TargetLost(event.targetName),
    },
    PlatformPoseUpdated() => PoseUpdated(
      targetName: event.targetName,
      pose: arTransformFromPlatform(event.pose),
    ),
    PlatformNodeTapped() => NodeTapped(targetName: event.targetName, nodeName: event.nodeName),
    PlatformErrorRaised() => ErrorRaised(ArError.fromPlatformCode(event.code, event.message)),
    PlatformFrameStats() => FrameStats(
      framesPerSecond: event.framesPerSecond,
      frameTimeMilliseconds: event.frameTimeMilliseconds,
    ),
  };
}
