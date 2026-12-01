import 'package:flutter_test/flutter_test.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';

/// A minimal implementation: it extends the interface, as a real one must.
class _FakePlatform extends TargetArPlatform {}

/// Breaks the rule: it implements the interface instead of extending it.
class _ImplementsOnlyPlatform implements TargetArPlatform {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  // `instance` is static state shared by every test in this file, so the test
  // that needs it empty must stay first.
  test('reading the instance before one is registered is a clear error', () {
    expect(() => TargetArPlatform.instance, throwsStateError);
  });

  test('a registered implementation is returned', () {
    final fake = _FakePlatform();
    TargetArPlatform.instance = fake;
    expect(TargetArPlatform.instance, same(fake));
  });

  test('an implementation that only implements the interface is rejected', () {
    expect(() => TargetArPlatform.instance = _ImplementsOnlyPlatform(), throwsA(anything));
  });

  group('every command is unimplemented until a platform overrides it', () {
    const geometry = ArViewGeometry(
      widthPixels: 1080,
      heightPixels: 2400,
      pixelRatio: 3,
      rotationDegrees: 0,
    );
    final platform = _FakePlatform();

    final commands = <String, void Function()>{
      'initialize': () => platform.initialize(licenseKey: 'key'),
      'createView': () => platform.createView(geometry),
      'resizeView': () => platform.resizeView(1, geometry),
      'setTargets': () => platform.setTargets(1, const []),
      'setContent': () => platform.setContent(1, 'target', null),
      'adjustModel': () => platform.adjustModel(1, 'target', const ArModelDelta(scaleBy: 2)),
      'resetModel': () => platform.resetModel(1, 'target'),
      'setTorch': () => platform.setTorch(1, true),
      'setFocusMode': () => platform.setFocusMode(1, FocusMode.fixed),
      'hitTest': () => platform.hitTest(1, 0, 0),
      'setPoseUpdates': () => platform.setPoseUpdates(1, PoseUpdates.off),
      'disposeView': () => platform.disposeView(1),
      'viewEvents': () => platform.viewEvents(1),
    };

    commands.forEach((name, command) {
      test(name, () => expect(command, throwsUnimplementedError));
    });
  });
}
