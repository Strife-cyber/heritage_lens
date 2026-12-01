import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:target_ar_mobile/src/ar_source_resolver.dart';
import 'package:target_ar_mobile/src/messages.g.dart';
import 'package:target_ar_mobile/target_ar_mobile.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';
import 'package:vector_math/vector_math_64.dart';

/// Stands in for the native side: records every command, or fails them all.
class _FakeHostApi extends ArHostApi {
  final calls = <String>[];
  PlatformException? failWith;

  String? receivedLicenseKey;
  PlatformViewConfig? receivedConfig;
  PlatformViewGeometry? receivedGeometry;
  List<PlatformTargetSpec>? receivedTargets;
  String? receivedTargetName;
  PlatformModelSpec? receivedModel;
  PlatformFocusMode? receivedFocusMode;
  PlatformPoseUpdates? receivedPoseUpdates;
  PlatformModelDelta? receivedDelta;

  Future<void> _record(String name) async {
    calls.add(name);
    final failure = failWith;
    if (failure != null) {
      throw failure;
    }
  }

  @override
  Future<void> initialize(String licenseKey) async {
    receivedLicenseKey = licenseKey;
    await _record('initialize');
  }

  @override
  Future<PlatformViewHandle> createView(PlatformViewConfig config) async {
    receivedConfig = config;
    await _record('createView');
    return PlatformViewHandle(viewId: 4, textureId: 9);
  }

  @override
  Future<void> resizeView(int viewId, PlatformViewGeometry geometry) async {
    receivedGeometry = geometry;
    await _record('resizeView:$viewId');
  }

  @override
  Future<void> setTargets(int viewId, List<PlatformTargetSpec> targets) async {
    receivedTargets = targets;
    await _record('setTargets:$viewId');
  }

  @override
  Future<void> setContent(int viewId, String targetName, PlatformModelSpec? model) async {
    receivedTargetName = targetName;
    receivedModel = model;
    await _record('setContent:$viewId');
  }

  @override
  Future<void> adjustModel(int viewId, String targetName, PlatformModelDelta delta) async {
    receivedDelta = delta;
    await _record('adjustModel:$viewId:$targetName');
  }

  @override
  Future<void> resetModel(int viewId, String targetName) =>
      _record('resetModel:$viewId:$targetName');

  @override
  Future<void> setTorch(int viewId, bool on) => _record('setTorch:$viewId:$on');

  @override
  Future<void> setFocusMode(int viewId, PlatformFocusMode mode) async {
    receivedFocusMode = mode;
    await _record('setFocusMode:$viewId');
  }

  @override
  Future<void> hitTest(int viewId, double x, double y) => _record('hitTest:$viewId:$x:$y');

  @override
  Future<void> setPoseUpdates(int viewId, PlatformPoseUpdates mode) async {
    receivedPoseUpdates = mode;
    await _record('setPoseUpdates:$viewId');
  }

  @override
  Future<void> disposeView(int viewId) => _record('disposeView:$viewId');
}

/// Pretends every source lives in `/cache`, so tests can see what was resolved.
class _FakeResolver implements ArSourceResolver {
  @override
  Future<String> resolveFile(ArSource source) async => '/cache/file/${_name(source)}';

  @override
  Future<String> resolveTargetDatabase(ArSource database) async => '/cache/db/${_name(database)}';

  String _name(ArSource source) => switch (source) {
    AssetSource(:final assetPath) => assetPath,
    FileSource(:final path) => path,
    UrlSource(:final url) => url.pathSegments.last,
  };
}

class _FailingResolver implements ArSourceResolver {
  @override
  Future<String> resolveFile(ArSource source) async => throw const AssetLoadError('no network');

  @override
  Future<String> resolveTargetDatabase(ArSource database) async =>
      throw const TargetLoadError('no network');
}

const _geometry = ArViewGeometry(
  widthPixels: 1080,
  heightPixels: 2400,
  pixelRatio: 3,
  rotationDegrees: 90,
);

void main() {
  late _FakeHostApi hostApi;
  late TargetArMobile platform;

  setUp(() {
    hostApi = _FakeHostApi();
    platform = TargetArMobile(hostApi: hostApi, resolver: _FakeResolver());
  });

  test('registerWith makes TargetArMobile the active platform', () {
    TargetArMobile.registerWith();

    expect(TargetArPlatform.instance, isA<TargetArMobile>());
  });

  group('commands are forwarded', () {
    test('initialize sends the license key', () async {
      await platform.initialize(licenseKey: 'my-key');

      expect(hostApi.receivedLicenseKey, 'my-key');
    });

    test('createView sends the geometry and returns the handle', () async {
      final handle = await platform.createView(_geometry);

      expect(handle, const ArViewHandle(viewId: 4, textureId: 9));
      expect(hostApi.receivedConfig?.geometry.widthPixels, 1080);
      expect(hostApi.receivedConfig?.geometry.rotationDegrees, 90);
    });

    test('resizeView sends the new geometry', () async {
      await platform.resizeView(4, _geometry);

      expect(hostApi.calls, ['resizeView:4']);
      expect(hostApi.receivedGeometry?.heightPixels, 2400);
    });

    test('setTargets resolves each target to local paths', () async {
      await platform.setTargets(4, const [
        ImageTarget.fromDatabase(database: ArSource.asset('catalog.xml'), name: 'poster'),
        ImageTarget.instant(name: 'photo', image: ArSource.file('p.png'), widthMeters: 0.2),
      ]);

      final targets = hostApi.receivedTargets!;
      expect(targets, hasLength(2));
      expect(
        targets[0],
        isA<PlatformDatabaseTarget>()
            .having((t) => t.name, 'name', 'poster')
            .having((t) => t.databasePath, 'databasePath', '/cache/db/catalog.xml'),
      );
      expect(
        targets[1],
        isA<PlatformInstantTarget>()
            .having((t) => t.imagePath, 'imagePath', '/cache/file/p.png')
            .having((t) => t.widthMeters, 'widthMeters', 0.2),
      );
    });

    test('setContent resolves the model file and converts its transform', () async {
      final model = ArModel(
        source: const ModelSource.asset('robot.glb'),
        transform: ArTransform(translation: Vector3(0, 0, 0.02), scale: 0.1),
        animation: const ArAnimation.loop(index: 2),
      );

      await platform.setContent(4, 'poster', model);

      expect(hostApi.receivedTargetName, 'poster');
      final sent = hostApi.receivedModel!;
      expect(sent.filePath, '/cache/file/robot.glb');
      expect(sent.transform.translationZ, closeTo(0.02, 1e-9));
      expect(sent.transform.scale, 0.1);
      expect(sent.animation?.index, 2);
      expect(sent.animation?.loop, isTrue);
    });

    test('setContent with no model removes the content', () async {
      await platform.setContent(4, 'poster', null);

      expect(hostApi.receivedModel, isNull);
      expect(hostApi.calls, ['setContent:4']);
    });

    test('adjustModel sends the step and resetModel names the target', () async {
      await platform.adjustModel(
        4,
        'poster',
        const ArModelDelta(scaleBy: 1.2, rotateByRadians: 0.3, moveXPixels: 5, moveYPixels: -7),
      );
      await platform.resetModel(4, 'poster');

      expect(hostApi.calls, ['adjustModel:4:poster', 'resetModel:4:poster']);
      final sent = hostApi.receivedDelta!;
      expect(sent.scaleBy, 1.2);
      expect(sent.rotateByRadians, 0.3);
      expect(sent.moveXPixels, 5);
      expect(sent.moveYPixels, -7);
    });

    test('torch, focus, hit test, pose updates and dispose are forwarded', () async {
      await platform.setTorch(4, true);
      await platform.setFocusMode(4, FocusMode.macro);
      await platform.hitTest(4, 10, 20);
      await platform.setPoseUpdates(4, PoseUpdates.everyFrame);
      await platform.disposeView(4);

      expect(hostApi.calls, [
        'setTorch:4:true',
        'setFocusMode:4',
        'hitTest:4:10.0:20.0',
        'setPoseUpdates:4',
        'disposeView:4',
      ]);
      expect(hostApi.receivedFocusMode, PlatformFocusMode.macro);
      expect(hostApi.receivedPoseUpdates, PlatformPoseUpdates.everyFrame);
    });
  });

  group('errors', () {
    test('a native error code becomes the matching ArError', () async {
      hostApi.failWith = PlatformException(code: ArErrorCode.license, message: 'key rejected');

      await expectLater(
        platform.initialize(licenseKey: 'bad'),
        throwsA(isA<LicenseError>().having((e) => e.message, 'message', 'key rejected')),
      );
    });

    test('an unknown native code becomes an EngineError', () async {
      hostApi.failWith = PlatformException(code: 'weird');

      await expectLater(platform.createView(_geometry), throwsA(isA<EngineError>()));
    });

    test('every command translates native errors', () async {
      hostApi.failWith = PlatformException(code: ArErrorCode.engine);
      final commands = <Future<void> Function()>[
        () => platform.resizeView(1, _geometry),
        () => platform.setTargets(1, const []),
        () => platform.setContent(1, 't', null),
        () => platform.adjustModel(1, 't', const ArModelDelta(scaleBy: 2)),
        () => platform.resetModel(1, 't'),
        () => platform.setTorch(1, true),
        () => platform.setFocusMode(1, FocusMode.fixed),
        () => platform.hitTest(1, 0, 0),
        () => platform.setPoseUpdates(1, PoseUpdates.off),
        () => platform.disposeView(1),
      ];

      for (final command in commands) {
        await expectLater(command(), throwsA(isA<EngineError>()));
      }
    });

    test('a resolver failure reaches the caller and native is never called', () async {
      final failing = TargetArMobile(hostApi: hostApi, resolver: _FailingResolver());

      await expectLater(
        failing.setContent(1, 't', ArModel(source: ModelSource.url(_unused))),
        throwsA(isA<AssetLoadError>()),
      );
      await expectLater(
        failing.setTargets(1, const [
          ImageTarget.fromDatabase(database: ArSource.asset('d.xml'), name: 'n'),
        ]),
        throwsA(isA<TargetLoadError>()),
      );
      expect(hostApi.calls, isEmpty);
    });
  });

  group('viewEvents', () {
    late StreamController<PlatformEvent> nativeEvents;
    late TargetArMobile eventPlatform;

    setUp(() {
      nativeEvents = StreamController<PlatformEvent>.broadcast();
      eventPlatform = TargetArMobile(hostApi: hostApi, eventStream: () => nativeEvents.stream);
    });

    tearDown(() => nativeEvents.close());

    PlatformTargetStatusChanged found(int viewId, String name) => PlatformTargetStatusChanged(
      viewId: viewId,
      targetName: name,
      status: PlatformTargetStatus.found,
    );

    test('delivers only the events of the requested view', () async {
      final received = <ArEvent>[];
      final subscription = eventPlatform.viewEvents(1).listen(received.add);

      nativeEvents
        ..add(found(2, 'other-view'))
        ..add(found(1, 'mine'));
      await Future<void>.delayed(Duration.zero);
      await subscription.cancel();

      expect(received, hasLength(1));
      expect(received.single, isA<TargetFound>().having((e) => e.name, 'name', 'mine'));
    });

    test('opens the native event stream only once for several views', () async {
      var opened = 0;
      final shared = TargetArMobile(
        hostApi: hostApi,
        eventStream: () {
          opened++;
          return nativeEvents.stream;
        },
      );

      final first = shared.viewEvents(1).listen((_) {});
      final second = shared.viewEvents(2).listen((_) {});
      await first.cancel();
      await second.cancel();

      expect(opened, 1);
    });
  });
}

final _unused = Uri.parse('https://example.test/robot.glb');
