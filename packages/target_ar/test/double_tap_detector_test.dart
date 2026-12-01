import 'package:flutter_test/flutter_test.dart';
import 'package:target_ar/src/double_tap_detector.dart';

void main() {
  late DoubleTapDetector detector;

  Duration ms(int milliseconds) => Duration(milliseconds: milliseconds);

  /// A quick tap: down at [at], up [heldMs] later at [liftedAt] (the same spot by default).
  bool tap(int pointer, Offset at, int atMs, {int heldMs = 40, Offset? liftedAt}) {
    detector.pointerDown(pointer, at, ms(atMs));
    return detector.pointerUp(pointer, liftedAt ?? at, ms(atMs + heldMs));
  }

  setUp(() {
    detector = DoubleTapDetector();
  });

  test('one tap is not a double tap', () {
    expect(tap(1, const Offset(100, 100), 0), isFalse);
  });

  test('two quick taps in the same place are a double tap', () {
    tap(1, const Offset(100, 100), 0);

    expect(tap(2, const Offset(104, 98), 150), isTrue);
  });

  test('a third tap starts over', () {
    tap(1, const Offset(100, 100), 0);
    tap(2, const Offset(100, 100), 150);

    expect(tap(3, const Offset(100, 100), 300), isFalse);
    expect(tap(4, const Offset(100, 100), 450), isTrue);
  });

  test('taps too far apart in time are not a double tap', () {
    tap(1, const Offset(100, 100), 0);

    expect(tap(2, const Offset(100, 100), 600), isFalse);
  });

  test('taps too far apart in place are not a double tap', () {
    tap(1, const Offset(50, 50), 0);

    expect(tap(2, const Offset(300, 300), 150), isFalse);
  });

  test('a long press is not a tap', () {
    tap(1, const Offset(100, 100), 0);

    expect(tap(2, const Offset(100, 100), 150, heldMs: 700), isFalse);
  });

  test('a finger that moved too far is not a tap', () {
    tap(1, const Offset(100, 100), 0);

    detector.pointerDown(2, const Offset(100, 100), ms(150));
    detector.pointerMove(2, const Offset(160, 100));

    expect(detector.pointerUp(2, const Offset(160, 100), ms(190)), isFalse);
  });

  test('a small wobble still is a tap', () {
    tap(1, const Offset(100, 100), 0);

    detector.pointerDown(2, const Offset(100, 100), ms(150));
    detector.pointerMove(2, const Offset(106, 103));

    expect(detector.pointerUp(2, const Offset(106, 103), ms(190)), isTrue);
  });

  test('a drag between two taps breaks the pair', () {
    tap(1, const Offset(100, 100), 0);
    detector.pointerDown(2, const Offset(100, 100), ms(80));
    detector.pointerMove(2, const Offset(200, 100));
    detector.pointerUp(2, const Offset(200, 100), ms(120));

    expect(tap(3, const Offset(100, 100), 160), isFalse);
  });

  test('a second finger turns a tap into something else', () {
    tap(1, const Offset(100, 100), 0);

    detector.pointerDown(2, const Offset(100, 100), ms(150));
    detector.pointerDown(3, const Offset(140, 100), ms(160));
    expect(detector.pointerUp(3, const Offset(140, 100), ms(180)), isFalse);
    expect(detector.pointerUp(2, const Offset(100, 100), ms(190)), isFalse);

    // The pinch also forgot the first tap.
    expect(tap(4, const Offset(100, 100), 250), isFalse);
  });

  test('a cancelled pointer forgets the first tap', () {
    tap(1, const Offset(100, 100), 0);
    detector.pointerDown(2, const Offset(100, 100), ms(100));
    detector.pointerCancel(2);

    expect(tap(3, const Offset(100, 100), 200), isFalse);
  });

  test('works again after a pinch is over', () {
    detector.pointerDown(1, const Offset(10, 10), ms(0));
    detector.pointerDown(2, const Offset(50, 10), ms(10));
    detector.pointerUp(1, const Offset(10, 10), ms(300));
    detector.pointerUp(2, const Offset(50, 10), ms(310));

    tap(3, const Offset(100, 100), 1000);
    expect(tap(4, const Offset(100, 100), 1150), isTrue);
  });
}
