import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';

import 'ar_controller.dart';
import 'double_tap_detector.dart';
import 'model_gesture_tracker.dart';

/// Shows the camera with 3D models anchored to image targets.
///
/// Call `TargetAr.initialize` once before showing this widget.
class ArView extends StatefulWidget {
  const ArView({
    super.key,
    required this.targets,
    this.content = const {},
    this.controller,
    this.poseUpdates = PoseUpdates.off,
    this.interactive = false,
    this.onTargetEvent,
    this.onPoseUpdated,
    this.onNodeTapped,
    this.loadingBuilder,
    this.errorBuilder,
  });

  /// The images to recognise.
  final List<ImageTarget> targets;

  /// The model to show on each target, keyed by the target's name.
  final Map<String, ArModel> content;

  /// Lets the app switch the torch, change focus and test taps.
  final ArController? controller;

  /// How often [onPoseUpdated] is called.
  final PoseUpdates poseUpdates;

  /// Lets the user handle the model with their fingers: drag with one finger to
  /// turn it, pinch with two to scale it, drag with two to move it, and double
  /// tap to put it back as [content] declared it.
  ///
  /// The gestures act on the model of the first target that has content.
  /// Scaling stays between 0.1 and 10 times the declared scale. Taps are not
  /// delayed, so a tap handler around this view (for `ArController.hitTest`)
  /// keeps working. The changes are lost when the app is paused and resumed.
  final bool interactive;

  /// A target was found, lost, or is tracked with reduced quality.
  final ValueChanged<TargetEvent>? onTargetEvent;

  /// The pose of a tracked target changed (see [poseUpdates]).
  final ValueChanged<PoseUpdated>? onPoseUpdated;

  /// The user tapped a model.
  final ValueChanged<NodeTapped>? onNodeTapped;

  /// Shown while the view is starting.
  final WidgetBuilder? loadingBuilder;

  /// Shown when the view cannot start or fails while running.
  final Widget Function(BuildContext context, ArError error)? errorBuilder;

  @override
  State<ArView> createState() => _ArViewState();
}

class _ArViewState extends State<ArView> {
  late final TargetArPlatform _platform = TargetArPlatform.instance;

  ArViewHandle? _handle;
  ArError? _error;
  StreamSubscription<ArEvent>? _events;
  ArViewGeometry? _requestedGeometry;
  bool _starting = false;
  bool _disposed = false;

  final ModelGestureTracker _gestures = ModelGestureTracker();
  final DoubleTapDetector _doubleTap = DoubleTapDetector();

  // Commands run one after another, so a quick sequence of widget updates
  // cannot interleave and leave native in a mixed state.
  Future<void> _queue = Future.value();

  @override
  void didUpdateWidget(ArView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final handle = _handle;
    if (handle == null) {
      // Not started yet: `_start` reads the current widget when it runs.
      return;
    }
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.detach();
      _attachController(handle);
    }
    if (oldWidget.poseUpdates != widget.poseUpdates) {
      _run(() => _platform.setPoseUpdates(handle.viewId, widget.poseUpdates));
    }
    if (!listEquals(oldWidget.targets, widget.targets)) {
      _run(() => _platform.setTargets(handle.viewId, widget.targets));
    }
    _syncContent(handle, oldWidget.content, widget.content);
  }

  @override
  void dispose() {
    _disposed = true;
    _events?.cancel();
    widget.controller?.detach();
    final handle = _handle;
    if (handle != null) {
      _release(handle);
    }
    super.dispose();
  }

  void _onLayout(BuildContext context, BoxConstraints constraints) {
    final media = MediaQuery.of(context);
    final pixelRatio = media.devicePixelRatio;
    final geometry = ArViewGeometry(
      widthPixels: (constraints.maxWidth * pixelRatio).round(),
      heightPixels: (constraints.maxHeight * pixelRatio).round(),
      pixelRatio: pixelRatio,
      // Flutter does not say which way the display is rotated, only whether it
      // is portrait or landscape; native code is the authority on the exact
      // rotation.
      rotationDegrees: media.orientation == Orientation.portrait ? 0 : 90,
    );
    if (geometry.widthPixels <= 0 || geometry.heightPixels <= 0) {
      return;
    }
    if (geometry == _requestedGeometry) {
      return;
    }
    _requestedGeometry = geometry;

    // Talking to native is a side effect, so it waits until layout is done.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed) {
        return;
      }
      final handle = _handle;
      if (handle != null) {
        _run(() => _platform.resizeView(handle.viewId, geometry));
      } else if (!_starting && _error == null) {
        _start(geometry);
      }
    });
  }

  Future<void> _start(ArViewGeometry geometry) async {
    _starting = true;
    try {
      final handle = await _platform.createView(geometry);
      if (_disposed) {
        await _release(handle);
        return;
      }
      _handle = handle;
      _attachController(handle);
      _events = _platform.viewEvents(handle.viewId).listen(_onEvent);

      await _platform.setPoseUpdates(handle.viewId, widget.poseUpdates);
      await _platform.setTargets(handle.viewId, widget.targets);
      for (final entry in widget.content.entries) {
        await _platform.setContent(handle.viewId, entry.key, entry.value);
      }
      if (!_disposed) {
        setState(() {});
      }
    } on ArError catch (error) {
      _fail(error);
    } finally {
      _starting = false;
    }
  }

  void _attachController(ArViewHandle handle) {
    widget.controller?.attach(
      platform: _platform,
      viewId: handle.viewId,
      pixelRatio: _requestedGeometry?.pixelRatio ?? 1,
    );
  }

  void _syncContent(ArViewHandle handle, Map<String, ArModel> before, Map<String, ArModel> after) {
    for (final name in before.keys) {
      if (!after.containsKey(name)) {
        _run(() => _platform.setContent(handle.viewId, name, null));
      }
    }
    for (final entry in after.entries) {
      if (before[entry.key] != entry.value) {
        _run(() => _platform.setContent(handle.viewId, entry.key, entry.value));
      }
    }
  }

  void _onEvent(ArEvent event) {
    switch (event) {
      case TargetEvent():
        widget.onTargetEvent?.call(event);
      case PoseUpdated():
        widget.onPoseUpdated?.call(event);
      case NodeTapped():
        widget.onNodeTapped?.call(event);
      case ErrorRaised(:final error):
        _fail(error);
      case FrameStats():
        break;
    }
  }

  /// Runs [command] after the previous ones; a failure puts the view in its
  /// error state.
  void _run(Future<void> Function() command) {
    _queue = _queue.then((_) async {
      if (_disposed) {
        return;
      }
      try {
        await command();
      } on ArError catch (error) {
        _fail(error);
      }
    });
  }

  void _fail(ArError error) {
    if (_disposed) {
      return;
    }
    setState(() => _error = error);
  }

  /// Gives a view back to native code. Nothing is left to do if it fails.
  Future<void> _release(ArViewHandle handle) async {
    try {
      await _platform.disposeView(handle.viewId);
    } on ArError {
      // The view is gone either way.
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _onLayout(context, constraints);
        return _buildContent(context);
      },
    );
  }

  Widget _buildContent(BuildContext context) {
    final error = _error;
    if (error != null) {
      return widget.errorBuilder?.call(context, error) ?? _DefaultError(error);
    }
    final handle = _handle;
    if (handle == null) {
      return widget.loadingBuilder?.call(context) ?? const SizedBox.expand();
    }
    final texture = Texture(textureId: handle.textureId);
    return widget.interactive ? _interactive(texture) : texture;
  }

  /// The name of the target whose model the gestures act on.
  String? get _gestureTargetName {
    for (final target in widget.targets) {
      if (widget.content.containsKey(target.name)) {
        return target.name;
      }
    }
    return null;
  }

  Widget _interactive(Widget child) {
    // The Listener sees every pointer without joining the gesture arena, so the
    // double tap does not hold back an app's own tap handler.
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) =>
          _doubleTap.pointerDown(event.pointer, event.position, event.timeStamp),
      onPointerMove: (event) => _doubleTap.pointerMove(event.pointer, event.position),
      onPointerCancel: (event) => _doubleTap.pointerCancel(event.pointer),
      onPointerUp: (event) {
        if (_doubleTap.pointerUp(event.pointer, event.position, event.timeStamp)) {
          _resetGestureModel();
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onScaleStart: (details) => _gestures.start(pointerCount: details.pointerCount),
        onScaleUpdate: _onScaleUpdate,
        child: child,
      ),
    );
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final delta = _gestures.update(
      pointerCount: details.pointerCount,
      scale: details.scale,
      focalPointDelta: details.focalPointDelta,
      pixelRatio: _requestedGeometry?.pixelRatio ?? 1,
    );
    final handle = _handle;
    final name = _gestureTargetName;
    if (delta == null || handle == null || name == null) {
      return;
    }
    // Steps are not queued behind the content commands: they come many times a
    // second, and a step for a model that is not there yet is dropped natively.
    _sendQuietly(() => _platform.adjustModel(handle.viewId, name, delta));
  }

  void _resetGestureModel() {
    final handle = _handle;
    final name = _gestureTargetName;
    if (handle == null || name == null) {
      return;
    }
    _sendQuietly(() => _platform.resetModel(handle.viewId, name));
  }

  /// Sends a gesture command without waiting. A failure is not worth losing the
  /// picture for: the model may simply be gone.
  void _sendQuietly(Future<void> Function() command) {
    unawaited(() async {
      try {
        await command();
      } on ArError {
        // Nothing to undo.
      }
    }());
  }
}

class _DefaultError extends StatelessWidget {
  const _DefaultError(this.error);

  final ArError error;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(error.message, textDirection: TextDirection.ltr, textAlign: TextAlign.center),
    );
  }
}
