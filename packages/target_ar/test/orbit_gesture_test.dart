import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:target_ar/src/orbit_gesture.dart';

void main() {
  test('one finger turns the model', () {
    final gesture = OrbitGesture()..down(1, Offset.zero);

    final step = gesture.move(1, const Offset(10, 5))!;

    expect(step.yaw, closeTo(-0.1, 1e-9));
    expect(step.pitch, closeTo(0.05, 1e-9));
    expect(step.zoom, 1);
  });

  test('two fingers moving apart zoom in without turning', () {
    final gesture = OrbitGesture()
      ..down(1, Offset.zero)
      ..down(2, const Offset(100, 0));

    final step = gesture.move(2, const Offset(200, 0))!;

    expect(step.zoom, 2);
    expect(step.yaw, 0);
  });

  test('after a finger lifts, the other one turns from where it is', () {
    final gesture = OrbitGesture()
      ..down(1, Offset.zero)
      ..down(2, const Offset(100, 0))
      ..up(1);

    expect(gesture.move(2, const Offset(110, 0))!.yaw, closeTo(-0.1, 1e-9));
  });

  test('an unknown pointer changes nothing', () {
    expect(OrbitGesture().move(7, const Offset(1, 1)), isNull);
  });
}
