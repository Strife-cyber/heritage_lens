import 'dart:ui';

/// One step of the 3D viewer's camera: turn by [yaw] and [pitch] (radians) and
/// zoom by a factor.
typedef OrbitStep = ({double yaw, double pitch, double zoom});

/// Turns raw pointer positions into camera steps: one finger turns the model,
/// two fingers pinch to zoom. No widgets in it, so it is tested on its own.
class OrbitGesture {
  OrbitGesture({this.radiansPerLogicalPixel = 0.01});

  final double radiansPerLogicalPixel;
  final Map<int, Offset> _pointers = {};

  void down(int pointer, Offset position) => _pointers[pointer] = position;

  void up(int pointer) => _pointers.remove(pointer);

  /// The step for this move, or null if it changes nothing.
  OrbitStep? move(int pointer, Offset position) {
    final previous = _pointers[pointer];
    if (previous == null) return null;
    final before = _spread();
    _pointers[pointer] = position;

    if (_pointers.length == 1) {
      final delta = position - previous;
      if (delta == Offset.zero) return null;
      // Dragging right turns the model to the right, so the camera goes left;
      // dragging down looks more from above.
      return (
        yaw: -delta.dx * radiansPerLogicalPixel,
        pitch: delta.dy * radiansPerLogicalPixel,
        zoom: 1,
      );
    }
    final after = _spread();
    if (before <= 0 || after <= 0 || before == after) return null;
    return (yaw: 0, pitch: 0, zoom: after / before);
  }

  /// The distance between the first two fingers.
  double _spread() {
    if (_pointers.length < 2) return 0;
    final points = _pointers.values.toList();
    return (points[0] - points[1]).distance;
  }
}
