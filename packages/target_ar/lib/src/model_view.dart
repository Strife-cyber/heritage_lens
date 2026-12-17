import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';

import 'double_tap_detector.dart';
import 'orbit_gesture.dart';

/// Shows a 3D model on a transparent background. Drag to turn it, pinch to zoom,
/// double tap to put it back. It needs no camera and no license key.
class ModelView extends StatefulWidget {
  const ModelView({super.key, required this.source, this.loadingBuilder, this.errorBuilder});

  final ModelSource source;

  /// Shown until the model is on screen.
  final WidgetBuilder? loadingBuilder;

  /// Shown when the model cannot be shown.
  final Widget Function(BuildContext context, ArError error)? errorBuilder;

  @override
  State<ModelView> createState() => _ModelViewState();
}

class _ModelViewState extends State<ModelView> {
  late final TargetArPlatform _platform = TargetArPlatform.instance;

  ArViewHandle? _handle;
  Size? _size;
  ArError? _error;
  bool _loaded = false;
  bool _starting = false;
  bool _disposed = false;

  final OrbitGesture _orbit = OrbitGesture();
  final DoubleTapDetector _doubleTap = DoubleTapDetector();

  @override
  void didUpdateWidget(ModelView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source && _handle != null) {
      setState(() {
        _loaded = false;
        _error = null;
      });
      _load(_handle!);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    final handle = _handle;
    if (handle != null) _quietly(() => _platform.disposeModelViewer(handle.viewId));
    super.dispose();
  }

  void _onLayout(Size pixels) {
    if (pixels == _size || pixels.isEmpty) return;
    _size = pixels;
    // Talking to native is a side effect, so it waits until layout is done.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed) return;
      final handle = _handle;
      if (handle != null) {
        _quietly(() => _platform.resizeModelViewer(handle.viewId, _width, _height));
      } else if (!_starting) {
        _start();
      }
    });
  }

  int get _width => _size!.width.round();
  int get _height => _size!.height.round();

  Future<void> _start() async {
    _starting = true;
    try {
      final handle = await _platform.createModelViewer(_width, _height);
      if (_disposed) {
        await _platform.disposeModelViewer(handle.viewId);
        return;
      }
      setState(() => _handle = handle);
      await _load(handle);
    } on ArError catch (error) {
      if (!_disposed) setState(() => _error = error);
    }
  }

  Future<void> _load(ArViewHandle handle) async {
    final source = widget.source;
    try {
      await _platform.loadViewerModel(handle.viewId, source);
      if (!_disposed && source == widget.source) setState(() => _loaded = true);
    } on ArError catch (error) {
      if (!_disposed && source == widget.source) setState(() => _error = error);
    }
  }

  /// A step that fails is not worth losing the picture for.
  void _quietly(Future<void> Function() command) {
    unawaited(() async {
      try {
        await command();
      } on ArError {
        // Nothing to undo.
      }
    }());
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _onLayout(constraints.biggest * MediaQuery.devicePixelRatioOf(context));
        final error = _error;
        if (error != null) {
          return widget.errorBuilder?.call(context, error) ?? const SizedBox.expand();
        }
        final handle = _handle;
        return Stack(
          fit: StackFit.expand,
          children: [
            if (handle != null) _interactive(handle),
            if (!_loaded) widget.loadingBuilder?.call(context) ?? const SizedBox.expand(),
          ],
        );
      },
    );
  }

  Widget _interactive(ArViewHandle handle) {
    // The eager recognizer wins the gesture arena at once, so that a scroll view
    // around this widget does not scroll while the model is being turned.
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: {
        EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
          EagerGestureRecognizer.new,
          (recognizer) {},
        ),
      },
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (event) {
          _orbit.down(event.pointer, event.position);
          _doubleTap.pointerDown(event.pointer, event.position, event.timeStamp);
        },
        onPointerMove: (event) {
          _doubleTap.pointerMove(event.pointer, event.position);
          final step = _orbit.move(event.pointer, event.position);
          if (step != null) {
            _quietly(
              () => _platform.orbitModelViewer(
                handle.viewId,
                yaw: step.yaw,
                pitch: step.pitch,
                zoom: step.zoom,
              ),
            );
          }
        },
        onPointerCancel: (event) {
          _orbit.up(event.pointer);
          _doubleTap.pointerCancel(event.pointer);
        },
        onPointerUp: (event) {
          _orbit.up(event.pointer);
          if (_doubleTap.pointerUp(event.pointer, event.position, event.timeStamp)) {
            _quietly(() => _platform.resetModelViewer(handle.viewId));
          }
        },
        child: Texture(textureId: handle.textureId),
      ),
    );
  }
}
