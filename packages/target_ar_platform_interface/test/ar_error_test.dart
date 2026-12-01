import 'package:flutter_test/flutter_test.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';

void main() {
  group('ArError.fromPlatformCode', () {
    final cases = <String, Matcher>{
      ArErrorCode.license: isA<LicenseError>(),
      ArErrorCode.deviceUnsupported: isA<DeviceNotSupported>(),
      ArErrorCode.cameraPermission: isA<CameraPermissionDenied>(),
      ArErrorCode.targetLoad: isA<TargetLoadError>(),
      ArErrorCode.assetLoad: isA<AssetLoadError>(),
      ArErrorCode.engine: isA<EngineError>(),
    };

    cases.forEach((code, matcher) {
      test('maps "$code" to its error type', () {
        expect(ArError.fromPlatformCode(code, 'boom'), matcher);
      });
    });

    test('keeps the native message', () {
      expect(ArError.fromPlatformCode(ArErrorCode.license, 'expired').message, 'expired');
    });

    test('uses an empty message when native sent none', () {
      expect(ArError.fromPlatformCode(ArErrorCode.engine, null).message, isEmpty);
    });

    test('an unknown code becomes an EngineError that names the code', () {
      final error = ArError.fromPlatformCode('somethingNew', 'oops');

      expect(error, isA<EngineError>());
      expect(error.message, contains('somethingNew'));
      expect(error.message, contains('oops'));
    });
  });

  test('a switch over ArError is exhaustive', () {
    String describe(ArError error) => switch (error) {
      LicenseError() => 'license',
      DeviceNotSupported() => 'device',
      CameraPermissionDenied() => 'camera',
      TargetLoadError() => 'target',
      AssetLoadError() => 'asset',
      EngineError() => 'engine',
    };

    expect(describe(const LicenseError('x')), 'license');
  });

  test('toString names the type and the message', () {
    expect(const AssetLoadError('bad glb').toString(), 'AssetLoadError: bad glb');
  });
}
