import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:target_ar/target_ar.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';

/// Records every command the view sends, and lets a test hold `createView` open.
class _FakePlatform extends TargetArPlatform {
  final calls = <String>[];
  final events = StreamController<ArEvent>.broadcast();

  Completer<ArViewHandle>? createViewGate;
  ArError? createViewFailure;
  ArViewGeometry? createdWith;
  ArViewGeometry? resizedTo;
  List<ImageTarget>? lastTargets;
  final contentByTarget = <String, ArModel?>{};
  FocusMode? lastFocusMode;
  ({double x, double y})? lastHitTest;
  final deltas = <ArModelDelta>[];
  ArError? adjustFailure;

  @override
  Future<ArViewHandle> createView(ArViewGeometry geometry) async {
    calls.add('createView');
    createdWith = geometry;
    final failure = createViewFailure;
    if (failure != null) {
      throw failure;
    }
    final gate = createViewGate;
    if (gate != null) {
      return gate.future;
    }
    return const ArViewHandle(viewId: 1, textureId: 42);
  }

  @override
  Future<void> resizeView(int viewId, ArViewGeometry geometry) async {
    calls.add('resizeView');
    resizedTo = geometry;
  }

  @override
  Future<void> setTargets(int viewId, List<ImageTarget> targets) async {
    calls.add('setTargets');
    lastTargets = targets;
  }

  @override
  Future<void> setContent(int viewId, String targetName, ArModel? model) async {
    calls.add('setContent:$targetName:${model == null ? 'removed' : 'set'}');
    contentByTarget[targetName] = model;
  }

  @override
  Future<void> adjustModel(int viewId, String targetName, ArModelDelta delta) async {
    calls.add('adjustModel:$targetName');
    deltas.add(delta);
    final failure = adjustFailure;
    if (failure != null) {
      throw failure;
    }
  }

  @override
  Future<void> resetModel(int viewId, String targetName) async {
    calls.add('resetModel:$targetName');
  }

  @override
  Future<void> setPoseUpdates(int viewId, PoseUpdates mode) async {
    calls.add('setPoseUpdates:${mode.name}');
  }

  @override
  Future<void> setTorch(int viewId, bool on) async {
    calls.add('setTorch:$on');
  }

  @override
  Future<void> setFocusMode(int viewId, FocusMode mode) async {
    calls.add('setFocusMode');
    lastFocusMode = mode;
  }

  @override
  Future<void> hitTest(int viewId, double x, double y) async {
    calls.add('hitTest');
    lastHitTest = (x: x, y: y);
  }

  @override
  Future<void> disposeView(int viewId) async {
    calls.add('disposeView');
  }

  @override
  Stream<ArEvent> viewEvents(int viewId) => events.stream;
}

const _poster = ImageTarget.fromDatabase(database: ArSource.asset('catalog.xml'), name: 'poster');
const _photo = ImageTarget.instant(
  name: 'photo',
  image: ArSource.file('photo.png'),
  widthMeters: 0.2,
);

ArModel _robot() => ArModel(source: const ModelSource.asset('robot.glb'));

Widget _app(Widget child, {Size size = const Size(200, 400)}) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: MediaQueryData(size: size, devicePixelRatio: 2),
      // Center loosens the test root's tight constraints so the size applies.
      child: Center(
        child: SizedBox(width: size.width, height: size.height, child: child),
      ),
    ),
  );
}

void main() {
  late _FakePlatform platform;

  setUp(() {
    platform = _FakePlatform();
    TargetArPlatform.instance = platform;
  });

  tearDown(() => platform.events.close());

  testWidgets('shows the loading widget until the view exists, then its texture', (tester) async {
    platform.createViewGate = Completer<ArViewHandle>();

    await tester.pumpWidget(
      _app(ArView(targets: const [_poster], loadingBuilder: (_) => const Text('loading'))),
    );
    await tester.pump();

    expect(find.text('loading'), findsOneWidget);
    expect(find.byType(Texture), findsNothing);

    platform.createViewGate!.complete(const ArViewHandle(viewId: 1, textureId: 42));
    await tester.pump();
    await tester.pump();

    expect(find.text('loading'), findsNothing);
    expect(tester.widget<Texture>(find.byType(Texture)).textureId, 42);
  });

  testWidgets('creates the view with the size in physical pixels', (tester) async {
    await tester.pumpWidget(_app(const ArView(targets: [_poster])));
    await tester.pump();

    expect(platform.createdWith?.widthPixels, 400);
    expect(platform.createdWith?.heightPixels, 800);
    expect(platform.createdWith?.pixelRatio, 2);
  });

  testWidgets('sets pose updates, targets and content, in that order', (tester) async {
    await tester.pumpWidget(
      _app(
        ArView(
          targets: const [_poster],
          content: {'poster': _robot()},
          poseUpdates: PoseUpdates.throttled,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(platform.calls, [
      'createView',
      'setPoseUpdates:throttled',
      'setTargets',
      'setContent:poster:set',
    ]);
  });

  testWidgets('forwards target, pose and tap events to the callbacks', (tester) async {
    final targetEvents = <TargetEvent>[];
    final poses = <PoseUpdated>[];
    final taps = <NodeTapped>[];

    await tester.pumpWidget(
      _app(
        ArView(
          targets: const [_poster],
          onTargetEvent: targetEvents.add,
          onPoseUpdated: poses.add,
          onNodeTapped: taps.add,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    platform.events
      ..add(const TargetFound('poster'))
      ..add(const TargetLost('poster'))
      ..add(PoseUpdated(targetName: 'poster', pose: ArTransform.identity()))
      ..add(const NodeTapped(targetName: 'poster', nodeName: 'robot'));
    await tester.pump();

    expect(targetEvents.map((e) => e.runtimeType), [TargetFound, TargetLost]);
    expect(poses.single.targetName, 'poster');
    expect(taps.single.nodeName, 'robot');
  });

  group('errors', () {
    testWidgets('a failure to create the view shows the error builder', (tester) async {
      platform.createViewFailure = const EngineError('no engine');

      await tester.pumpWidget(
        _app(
          ArView(
            targets: const [_poster],
            errorBuilder: (_, error) => Text('failed: ${error.message}'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('failed: no engine'), findsOneWidget);
    });

    testWidgets('an error event while running shows the error builder', (tester) async {
      await tester.pumpWidget(
        _app(
          ArView(
            targets: const [_poster],
            errorBuilder: (_, error) => Text('failed: ${error.runtimeType}'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      platform.events.add(const ErrorRaised(AssetLoadError('bad glb')));
      // One pump delivers the event, the next draws the error state.
      await tester.pump();
      await tester.pump();

      expect(find.text('failed: AssetLoadError'), findsOneWidget);
    });

    testWidgets('without an error builder the message is shown', (tester) async {
      platform.createViewFailure = const LicenseError('key rejected');

      await tester.pumpWidget(_app(const ArView(targets: [_poster])));
      await tester.pump();
      await tester.pump();

      expect(find.text('key rejected'), findsOneWidget);
    });
  });

  group('updates', () {
    Future<void> start(WidgetTester tester, Widget view) async {
      await tester.pumpWidget(_app(view));
      await tester.pump();
      await tester.pump();
      platform.calls.clear();
    }

    testWidgets('changed targets are sent again, unchanged ones are not', (tester) async {
      await start(tester, const ArView(targets: [_poster]));

      await tester.pumpWidget(_app(const ArView(targets: [_poster])));
      await tester.pump();
      expect(platform.calls, isEmpty);

      await tester.pumpWidget(_app(const ArView(targets: [_poster, _photo])));
      await tester.pump();
      expect(platform.calls, ['setTargets']);
      expect(platform.lastTargets, hasLength(2));
    });

    testWidgets('added, changed and removed content is sent', (tester) async {
      await start(tester, ArView(targets: const [_poster], content: {'poster': _robot()}));

      await tester.pumpWidget(
        _app(
          ArView(
            targets: const [_poster],
            content: {
              'poster': ArModel(source: const ModelSource.asset('other.glb')),
              'photo': _robot(),
            },
          ),
        ),
      );
      await tester.pump();
      expect(platform.calls, unorderedEquals(['setContent:poster:set', 'setContent:photo:set']));

      platform.calls.clear();
      await tester.pumpWidget(_app(const ArView(targets: [_poster])));
      await tester.pump();
      expect(
        platform.calls,
        unorderedEquals(['setContent:poster:removed', 'setContent:photo:removed']),
      );
    });

    testWidgets('a new pose update mode is sent', (tester) async {
      await start(tester, const ArView(targets: [_poster]));

      await tester.pumpWidget(
        _app(const ArView(targets: [_poster], poseUpdates: PoseUpdates.everyFrame)),
      );
      await tester.pump();

      expect(platform.calls, ['setPoseUpdates:everyFrame']);
    });

    testWidgets('a size change resizes the native view', (tester) async {
      await start(tester, const ArView(targets: [_poster]));

      await tester.pumpWidget(_app(const ArView(targets: [_poster]), size: const Size(400, 200)));
      await tester.pump();
      await tester.pump();

      expect(platform.calls, ['resizeView']);
      expect(platform.resizedTo?.widthPixels, 800);
      expect(platform.resizedTo?.rotationDegrees, 90);
    });
  });

  group('lifecycle', () {
    testWidgets('removing the view releases the native view', (tester) async {
      await tester.pumpWidget(_app(const ArView(targets: [_poster])));
      await tester.pump();
      await tester.pump();

      await tester.pumpWidget(_app(const SizedBox()));
      await tester.pump();

      expect(platform.calls.last, 'disposeView');
    });

    testWidgets('removing the view while it starts still releases the native view', (tester) async {
      platform.createViewGate = Completer<ArViewHandle>();
      await tester.pumpWidget(_app(const ArView(targets: [_poster])));
      await tester.pump();

      await tester.pumpWidget(_app(const SizedBox()));
      platform.createViewGate!.complete(const ArViewHandle(viewId: 1, textureId: 42));
      await tester.pump();
      await tester.pump();

      expect(platform.calls, ['createView', 'disposeView']);
    });
  });

  group('ArController', () {
    testWidgets('is attached while the view runs and detached afterwards', (tester) async {
      final controller = ArController();
      expect(controller.isAttached, isFalse);

      await tester.pumpWidget(_app(ArView(targets: const [_poster], controller: controller)));
      await tester.pump();
      await tester.pump();
      expect(controller.isAttached, isTrue);

      await tester.pumpWidget(_app(const SizedBox()));
      await tester.pump();
      expect(controller.isAttached, isFalse);
    });

    testWidgets('routes torch, focus and hit test to the view', (tester) async {
      final controller = ArController();
      await tester.pumpWidget(_app(ArView(targets: const [_poster], controller: controller)));
      await tester.pump();
      await tester.pump();

      await controller.setTorch(true);
      await controller.setFocusMode(FocusMode.macro);
      await controller.hitTest(const Offset(10, 20));

      expect(platform.calls, containsAll(['setTorch:true', 'setFocusMode', 'hitTest']));
      expect(platform.lastFocusMode, FocusMode.macro);
      // Logical pixels are converted to physical ones (ratio 2).
      expect(platform.lastHitTest, (x: 20.0, y: 40.0));
    });

    testWidgets('resetModel names the target to put back', (tester) async {
      final controller = ArController();
      await tester.pumpWidget(_app(ArView(targets: const [_poster], controller: controller)));
      await tester.pump();
      await tester.pump();

      await controller.resetModel('poster');

      expect(platform.calls, contains('resetModel:poster'));
    });

    test('calling it before a view is running is a clear error', () {
      expect(() => ArController().setTorch(true), throwsStateError);
      expect(() => ArController().resetModel('poster'), throwsStateError);
    });
  });

  group('interactive', () {
    Future<void> start(WidgetTester tester, ArView view) async {
      await tester.pumpWidget(_app(view));
      await tester.pump();
      await tester.pump();
      platform.calls.clear();
    }

    final viewCenter = const Offset(
      400,
      300,
    ); // the 200 x 400 view, centered in the 800 x 600 test surface

    /// `tester.tapAt` stamps every event with time zero, which would make every pair of taps look
    /// simultaneous; a finger on a real device carries the time it touched.
    Future<void> tapAtTime(WidgetTester tester, int pointer, int atMs) async {
      await tester.sendEventToBinding(
        PointerDownEvent(
          pointer: pointer,
          position: viewCenter,
          timeStamp: Duration(milliseconds: atMs),
        ),
      );
      await tester.sendEventToBinding(
        PointerUpEvent(
          pointer: pointer,
          position: viewCenter,
          timeStamp: Duration(milliseconds: atMs + 40),
        ),
      );
    }

    ArView interactiveView({
      List<ImageTarget> targets = const [_poster],
      Map<String, ArModel>? content,
    }) => ArView(targets: targets, content: content ?? {'poster': _robot()}, interactive: true);

    testWidgets('one finger dragging sideways turns the model', (tester) async {
      await start(tester, interactiveView());

      await tester.dragFrom(viewCenter, const Offset(60, 0));
      await tester.pump();

      expect(platform.calls, everyElement('adjustModel:poster'));
      expect(platform.deltas, isNotEmpty);
      final turned = platform.deltas.fold<double>(0, (sum, d) => sum + d.rotateByRadians);
      expect(turned, greaterThan(0.3));
      expect(platform.deltas.every((d) => d.scaleBy == 1 && d.moveXPixels == 0), isTrue);
    });

    testWidgets('two fingers moving apart scale the model up', (tester) async {
      await start(tester, interactiveView());

      final first = await tester.startGesture(viewCenter - const Offset(10, 0));
      final second = await tester.startGesture(viewCenter + const Offset(10, 0));
      await tester.pump();
      await first.moveBy(const Offset(-40, 0));
      await second.moveBy(const Offset(40, 0));
      await tester.pump();
      await first.up();
      await second.up();
      await tester.pump();

      final scaled = platform.deltas.fold<double>(1, (product, d) => product * d.scaleBy);
      expect(scaled, greaterThan(2)); // the fingers went from 20 to 100 apart, in a few steps
      expect(platform.deltas.every((d) => d.rotateByRadians == 0), isTrue);
    });

    testWidgets('two fingers dragging together move the model, in physical pixels', (tester) async {
      await start(tester, interactiveView());

      final first = await tester.startGesture(viewCenter - const Offset(10, 0));
      final second = await tester.startGesture(viewCenter + const Offset(10, 0));
      await tester.pump();
      await first.moveBy(const Offset(0, 30));
      await second.moveBy(const Offset(0, 30));
      await tester.pump();
      await first.up();
      await second.up();
      await tester.pump();

      final movedDown = platform.deltas.fold<double>(0, (sum, d) => sum + d.moveYPixels);
      expect(movedDown, closeTo(60, 1)); // 30 logical pixels at a ratio of 2
    });

    testWidgets('a double tap puts the model back', (tester) async {
      await start(tester, interactiveView());

      await tapAtTime(tester, 101, 0);
      await tapAtTime(tester, 102, 150);
      await tester.pump();

      expect(platform.calls, ['resetModel:poster']);
    });

    testWidgets('two taps far apart in time are not a double tap', (tester) async {
      await start(tester, interactiveView());

      await tapAtTime(tester, 101, 0);
      await tapAtTime(tester, 102, 700);
      await tester.pump();

      expect(platform.calls, isEmpty);
    });

    testWidgets('a single tap is not held back for an app tap handler', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_app(GestureDetector(onTap: () => taps++, child: interactiveView())));
      await tester.pump();
      await tester.pump();

      await tester.tapAt(viewCenter);
      await tester.pump(); // no waiting for a double-tap timeout

      expect(taps, 1);
      expect(platform.calls, isNot(contains('resetModel:poster')));
    });

    testWidgets('without interactive nothing is sent', (tester) async {
      await start(tester, ArView(targets: const [_poster], content: {'poster': _robot()}));

      await tester.dragFrom(viewCenter, const Offset(60, 0));
      await tester.tapAt(viewCenter);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tapAt(viewCenter);
      await tester.pump();

      expect(platform.calls, isEmpty);
    });

    testWidgets('with no content there is no model to act on', (tester) async {
      await start(tester, interactiveView(content: const {}));

      await tester.dragFrom(viewCenter, const Offset(60, 0));
      await tester.tapAt(viewCenter);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tapAt(viewCenter);
      await tester.pump();

      expect(platform.calls, isEmpty);
    });

    testWidgets('acts on the model of the first target that has content', (tester) async {
      await start(
        tester,
        interactiveView(targets: const [_photo, _poster], content: {'poster': _robot()}),
      );

      await tester.dragFrom(viewCenter, const Offset(60, 0));
      await tester.pump();

      expect(platform.calls, everyElement('adjustModel:poster'));
      expect(platform.calls, isNotEmpty);
    });

    testWidgets('a step that fails does not break the view', (tester) async {
      platform.adjustFailure = const EngineError('no such model');
      await start(tester, interactiveView());

      await tester.dragFrom(viewCenter, const Offset(60, 0));
      await tester.pump();
      await tester.pump();

      expect(find.byType(Texture), findsOneWidget);
      expect(find.text('no such model'), findsNothing);
    });
  });
}
