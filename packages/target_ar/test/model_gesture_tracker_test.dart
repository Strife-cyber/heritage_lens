import 'package:flutter_test/flutter_test.dart';
import 'package:target_ar/src/model_gesture_tracker.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';

void main() {
  late ModelGestureTracker tracker;

  ArModelDelta? update(
    int fingers, {
    double scale = 1,
    Offset move = Offset.zero,
    double ratio = 2,
  }) {
    return tracker.update(
      pointerCount: fingers,
      scale: scale,
      focalPointDelta: move,
      pixelRatio: ratio,
    );
  }

  setUp(() {
    tracker = ModelGestureTracker();
  });

  group('one finger', () {
    setUp(() => tracker.start(pointerCount: 1));

    test('turns the model by how far it moved sideways', () {
      final delta = update(1, move: const Offset(10, 0));

      expect(delta?.rotateByRadians, closeTo(0.1, 1e-12));
      expect(delta?.scaleBy, 1);
      expect(delta?.moveXPixels, 0);
      expect(delta?.moveYPixels, 0);
    });

    test('dragging right and left turn opposite ways', () {
      expect(update(1, move: const Offset(5, 0))!.rotateByRadians, greaterThan(0));
      expect(update(1, move: const Offset(-5, 0))!.rotateByRadians, lessThan(0));
    });

    test('a vertical drag changes nothing', () {
      expect(update(1, move: const Offset(0, 30)), isNull);
    });

    test('the turn per pixel can be chosen', () {
      tracker = ModelGestureTracker(radiansPerLogicalPixel: 0.5)..start(pointerCount: 1);

      expect(update(1, move: const Offset(2, 0))?.rotateByRadians, closeTo(1.0, 1e-12));
    });
  });

  group('two fingers', () {
    setUp(() => tracker.start(pointerCount: 2));

    test('send the change of the pinch, not its total', () {
      expect(update(2, scale: 1.2)?.scaleBy, closeTo(1.2, 1e-12));
      expect(update(2, scale: 1.5)?.scaleBy, closeTo(1.25, 1e-12)); // 1.5 / 1.2
      expect(update(2, scale: 0.75)?.scaleBy, closeTo(0.5, 1e-12));
    });

    test('moving them moves the model, in physical pixels', () {
      final delta = update(2, move: const Offset(4, -3), ratio: 3);

      expect(delta?.moveXPixels, 12);
      expect(delta?.moveYPixels, -9);
      expect(delta?.scaleBy, 1);
      expect(delta?.rotateByRadians, 0);
    });

    test('a pinch and a move arrive in one step', () {
      final delta = update(2, scale: 2, move: const Offset(1, 1));

      expect(delta?.scaleBy, 2);
      expect(delta?.moveXPixels, 2);
      expect(delta?.moveYPixels, 2);
    });

    test('holding still changes nothing', () {
      expect(update(2), isNull);
    });

    test('a pinch that did not change since the last update changes nothing', () {
      update(2, scale: 1.3);

      expect(update(2, scale: 1.3), isNull);
    });
  });

  group('the number of fingers changes', () {
    test('a second finger only sets a new baseline, then pinching continues from it', () {
      tracker.start(pointerCount: 1);
      update(1, move: const Offset(10, 0));

      // The second finger lands: the center jumps, so this update is ignored.
      expect(update(2, scale: 1, move: const Offset(80, 0)), isNull);
      // Flutter measures the pinch from the new fingers: it starts again at 1.
      expect(update(2, scale: 1.1)?.scaleBy, closeTo(1.1, 1e-12));
    });

    test('lifting a finger goes back to turning, without a jump', () {
      tracker.start(pointerCount: 2);
      update(2, scale: 1.4);

      expect(update(1, move: const Offset(-60, 0)), isNull);
      expect(update(1, move: const Offset(3, 0))?.rotateByRadians, closeTo(0.03, 1e-12));
    });

    test('a pinch baseline from before the change is not reused', () {
      tracker.start(pointerCount: 2);
      update(2, scale: 3);
      update(1);
      update(2, scale: 1);

      // 1.5 against the new baseline of 1, not against the old 3.
      expect(update(2, scale: 1.5)?.scaleBy, closeTo(1.5, 1e-12));
    });
  });

  test('start forgets the previous gesture', () {
    tracker.start(pointerCount: 2);
    update(2, scale: 4);

    tracker.start(pointerCount: 2);

    expect(update(2, scale: 2)?.scaleBy, closeTo(2, 1e-12));
  });

  test('no fingers gives no step', () {
    tracker.start(pointerCount: 0);

    expect(update(0, scale: 2, move: const Offset(5, 5)), isNull);
  });
}
