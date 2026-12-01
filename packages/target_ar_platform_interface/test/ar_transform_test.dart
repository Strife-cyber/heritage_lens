import 'package:flutter_test/flutter_test.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';
import 'package:vector_math/vector_math_64.dart';

void main() {
  test('identity changes nothing', () {
    final transform = ArTransform.identity();

    expect(transform.translation, Vector3.zero());
    expect(transform.rotation, Quaternion.identity());
    expect(transform.scale, 1);
  });

  test('copies the vectors it is given', () {
    final offset = Vector3(1, 2, 3);
    final transform = ArTransform(translation: offset);

    offset.x = 99;

    expect(transform.translation.x, 1);
  });

  test('transforms with the same values are equal', () {
    final a = ArTransform(translation: Vector3(0, 0, 0.02), scale: 0.1);
    final b = ArTransform(translation: Vector3(0, 0, 0.02), scale: 0.1);

    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(ArTransform(scale: 0.2)));
  });
}
