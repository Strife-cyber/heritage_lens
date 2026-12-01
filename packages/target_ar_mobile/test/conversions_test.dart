import 'package:flutter_test/flutter_test.dart';
import 'package:target_ar_mobile/src/conversions.dart';
import 'package:target_ar_mobile/src/messages.g.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';
import 'package:vector_math/vector_math_64.dart';

void main() {
  group('transforms', () {
    test('survive a round trip', () {
      final original = ArTransform(
        translation: Vector3(0, 0, 0.02),
        rotation: Quaternion(0, 0, 0.7071, 0.7071),
        scale: 0.1,
      );

      expect(arTransformFromPlatform(platformTransformFromAr(original)), original);
    });
  });

  group('model steps', () {
    test('keep every value', () {
      final message = platformModelDeltaFromAr(
        const ArModelDelta(scaleBy: 1.5, rotateByRadians: -0.25, moveXPixels: 12, moveYPixels: -3),
      );

      expect(message.scaleBy, 1.5);
      expect(message.rotateByRadians, -0.25);
      expect(message.moveXPixels, 12);
      expect(message.moveYPixels, -3);
    });

    test('a default step is the identity step', () {
      final message = platformModelDeltaFromAr(const ArModelDelta());

      expect(message.scaleBy, 1);
      expect(message.rotateByRadians, 0);
      expect(message.moveXPixels, 0);
      expect(message.moveYPixels, 0);
    });
  });

  group('events', () {
    PlatformTargetStatusChanged status(PlatformTargetStatus value) =>
        PlatformTargetStatusChanged(viewId: 1, targetName: 'poster', status: value);

    test('a found status becomes TargetFound', () {
      expect(
        arEventFromPlatform(status(PlatformTargetStatus.found)),
        isA<TargetFound>().having((e) => e.name, 'name', 'poster'),
      );
    });

    test('limited and lost statuses map to their own events', () {
      expect(arEventFromPlatform(status(PlatformTargetStatus.limited)), isA<TargetLimited>());
      expect(arEventFromPlatform(status(PlatformTargetStatus.lost)), isA<TargetLost>());
    });

    test('a native error event becomes ErrorRaised with the matching ArError', () {
      final event = PlatformErrorRaised(viewId: 1, code: ArErrorCode.assetLoad, message: 'bad glb');

      expect(
        arEventFromPlatform(event),
        isA<ErrorRaised>().having((e) => e.error, 'error', isA<AssetLoadError>()),
      );
    });

    test('every event reports its view', () {
      final pose = platformTransformFromAr(ArTransform.identity());
      final events = <PlatformEvent>[
        PlatformTargetStatusChanged(viewId: 7, targetName: 't', status: PlatformTargetStatus.found),
        PlatformPoseUpdated(viewId: 7, targetName: 't', pose: pose),
        PlatformNodeTapped(viewId: 7, targetName: 't', nodeName: 'n'),
        PlatformErrorRaised(viewId: 7, code: 'engine', message: ''),
        PlatformFrameStats(viewId: 7, framesPerSecond: 30, frameTimeMilliseconds: 6),
      ];

      expect(events.map(viewIdOfEvent), everyElement(7));
    });
  });
}
