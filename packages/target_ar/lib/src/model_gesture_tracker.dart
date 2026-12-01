import 'dart:ui';

import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';

/// Turns the updates of Flutter's scale gesture into small steps for a model:
/// one finger turns it, two fingers pinch it bigger or smaller and drag it.
///
/// Flutter reports the pinch as a total since the gesture began (`scale`); the
/// platform wants the change since the last step, so this class remembers the
/// last value. It has no widgets in it, so it is tested on its own.
class ModelGestureTracker {
  ModelGestureTracker({this.radiansPerLogicalPixel = 0.01});

  /// How far one finger turns the model for each logical pixel it travels
  /// sideways. Dragging right turns it counter-clockwise seen from above.
  final double radiansPerLogicalPixel;

  int _pointerCount = 0;
  double _lastScale = 1;

  /// A new gesture begins with [pointerCount] fingers: forget the previous one.
  void start({required int pointerCount}) {
    _pointerCount = pointerCount;
    _lastScale = 1;
  }

  /// The next step, or null if this update changes nothing.
  ///
  /// [scale] is the pinch total since the gesture began or since the number of
  /// fingers last changed, [focalPointDelta] is how far the fingers' center
  /// moved since the last update (logical pixels), and [pixelRatio] converts
  /// that to the physical pixels the platform expects.
  ArModelDelta? update({
    required int pointerCount,
    required double scale,
    required Offset focalPointDelta,
    required double pixelRatio,
  }) {
    if (pointerCount != _pointerCount) {
      // A finger came or went. The center and the pinch are measured from
      // somewhere new, so this update is only used to find the new baseline.
      _pointerCount = pointerCount;
      _lastScale = scale;
      return null;
    }

    final ArModelDelta delta;
    if (pointerCount == 1) {
      delta = ArModelDelta(rotateByRadians: focalPointDelta.dx * radiansPerLogicalPixel);
    } else if (pointerCount >= 2) {
      final scaleBy = _lastScale > 0 ? scale / _lastScale : 1.0;
      _lastScale = scale;
      delta = ArModelDelta(
        scaleBy: scaleBy,
        moveXPixels: focalPointDelta.dx * pixelRatio,
        moveYPixels: focalPointDelta.dy * pixelRatio,
      );
    } else {
      return null;
    }
    return delta.isNoChange ? null : delta;
  }
}
