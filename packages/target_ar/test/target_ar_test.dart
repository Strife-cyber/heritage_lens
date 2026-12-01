import 'package:flutter_test/flutter_test.dart';
import 'package:target_ar/target_ar.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';

/// Records what the app-facing package asks of the platform.
class _RecordingPlatform extends TargetArPlatform {
  String? receivedLicenseKey;

  @override
  Future<void> initialize({required String licenseKey}) async {
    receivedLicenseKey = licenseKey;
  }
}

void main() {
  test('initialize passes the license key to the registered platform', () async {
    final platform = _RecordingPlatform();
    TargetArPlatform.instance = platform;

    await TargetAr.initialize(licenseKey: 'my-key');

    expect(platform.receivedLicenseKey, 'my-key');
  });

  test('the public API is usable from the target_ar import alone', () {
    // Everything an app needs to describe its content, without importing the
    // platform interface.
    final model = ArModel(
      source: const ModelSource.asset('robot.glb'),
      transform: ArTransform(scale: 0.1),
      animation: const ArAnimation.loop(index: 0),
    );
    const target = ImageTarget.instant(
      name: 'photo',
      image: ArImageSource.file('photo.png'),
      widthMeters: 0.2,
    );

    expect(model.animation?.loop, isTrue);
    expect(target.name, 'photo');
    expect(ArController().isAttached, isFalse);
  });
}
