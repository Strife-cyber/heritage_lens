import 'package:flutter_test/flutter_test.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';
import 'package:vector_math/vector_math_64.dart';

void main() {
  group('ArSource', () {
    test('sources with the same location are equal', () {
      expect(const ArSource.asset('a.glb'), const ArSource.asset('a.glb'));
      expect(const ArSource.file('/tmp/a.glb'), const ArSource.file('/tmp/a.glb'));
      expect(
        ArSource.url(Uri.parse('https://x.test/a.glb')),
        ArSource.url(Uri.parse('https://x.test/a.glb')),
      );
    });

    test('an asset and a file with the same text are different', () {
      expect(const ArSource.asset('a.glb'), isNot(const ArSource.file('a.glb')));
    });

    test('ModelSource and ArImageSource name the same type', () {
      expect(const ModelSource.asset('a.glb'), const ArImageSource.asset('a.glb'));
    });
  });

  group('ImageTarget', () {
    test('database targets with the same name and database are equal', () {
      const a = ImageTarget.fromDatabase(database: ArSource.asset('db.xml'), name: 'poster');
      const b = ImageTarget.fromDatabase(database: ArSource.asset('db.xml'), name: 'poster');

      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('instant targets differ when the size differs', () {
      const a = ImageTarget.instant(name: 'p', image: ArSource.file('p.png'), widthMeters: 0.2);
      const b = ImageTarget.instant(name: 'p', image: ArSource.file('p.png'), widthMeters: 0.3);

      expect(a, isNot(b));
    });

    test('a switch over ImageTarget is exhaustive', () {
      String kind(ImageTarget target) => switch (target) {
        DatabaseImageTarget() => 'database',
        InstantImageTarget() => 'instant',
      };

      expect(
        kind(const ImageTarget.fromDatabase(database: ArSource.asset('d.xml'), name: 'n')),
        'database',
      );
    });
  });

  group('ArModel', () {
    test('has no offset unless given one', () {
      final model = ArModel(source: const ModelSource.asset('a.glb'));

      expect(model.transform, ArTransform.identity());
      expect(model.animation, isNull);
    });

    test('models with the same content are equal', () {
      ArModel make() => ArModel(
        source: const ModelSource.asset('a.glb'),
        transform: ArTransform(translation: Vector3(0, 0, 0.02), scale: 0.1),
        animation: const ArAnimation.loop(index: 0),
      );

      expect(make(), make());
      expect(make().hashCode, make().hashCode);
    });

    test('a different animation makes a different model', () {
      final looping = ArModel(
        source: const ModelSource.asset('a.glb'),
        animation: const ArAnimation.loop(index: 0),
      );
      final once = ArModel(
        source: const ModelSource.asset('a.glb'),
        animation: const ArAnimation.once(index: 0),
      );

      expect(looping, isNot(once));
    });
  });

  group('view types', () {
    test('geometry compares by value', () {
      const a = ArViewGeometry(
        widthPixels: 1080,
        heightPixels: 2400,
        pixelRatio: 3,
        rotationDegrees: 0,
      );
      const b = ArViewGeometry(
        widthPixels: 1080,
        heightPixels: 2400,
        pixelRatio: 3,
        rotationDegrees: 0,
      );
      const c = ArViewGeometry(
        widthPixels: 2400,
        heightPixels: 1080,
        pixelRatio: 3,
        rotationDegrees: 90,
      );

      expect(a, b);
      expect(a, isNot(c));
    });

    test('a handle compares by value', () {
      expect(
        const ArViewHandle(viewId: 1, textureId: 5),
        const ArViewHandle(viewId: 1, textureId: 5),
      );
    });
  });
}
