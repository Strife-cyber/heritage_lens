import 'package:flutter_test/flutter_test.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';

void main() {
  test('a switch over ArEvent is exhaustive', () {
    String describe(ArEvent event) => switch (event) {
      TargetFound(:final name) => 'found $name',
      TargetLost(:final name) => 'lost $name',
      TargetLimited(:final name) => 'limited $name',
      PoseUpdated(:final targetName) => 'pose $targetName',
      NodeTapped(:final nodeName) => 'tapped $nodeName',
      ErrorRaised(:final error) => 'error ${error.message}',
      FrameStats(:final framesPerSecond) => 'fps $framesPerSecond',
    };

    expect(describe(const TargetFound('poster')), 'found poster');
    expect(describe(const ErrorRaised(EngineError('boom'))), 'error boom');
  });
}
