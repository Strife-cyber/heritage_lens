import 'package:flutter_test/flutter_test.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';

void main() {
  test('a step with no arguments changes nothing', () {
    const delta = ArModelDelta();

    expect(delta.scaleBy, 1);
    expect(delta.rotateByRadians, 0);
    expect(delta.moveXPixels, 0);
    expect(delta.moveYPixels, 0);
    expect(delta.isNoChange, isTrue);
  });

  test('any one change makes it a change', () {
    expect(const ArModelDelta(scaleBy: 1.1).isNoChange, isFalse);
    expect(const ArModelDelta(rotateByRadians: 0.1).isNoChange, isFalse);
    expect(const ArModelDelta(moveXPixels: 1).isNoChange, isFalse);
    expect(const ArModelDelta(moveYPixels: -1).isNoChange, isFalse);
  });

  test('steps with the same values are equal', () {
    expect(
      const ArModelDelta(scaleBy: 2, moveXPixels: 3),
      const ArModelDelta(scaleBy: 2, moveXPixels: 3),
    );
    expect(
      const ArModelDelta(scaleBy: 2, moveXPixels: 3).hashCode,
      const ArModelDelta(scaleBy: 2, moveXPixels: 3).hashCode,
    );
    expect(const ArModelDelta(scaleBy: 2), isNot(const ArModelDelta(scaleBy: 3)));
    expect(const ArModelDelta(moveXPixels: 1), isNot(const ArModelDelta(moveYPixels: 1)));
  });
}
