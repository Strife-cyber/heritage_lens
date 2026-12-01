import 'dart:ui';

import 'package:flutter/gestures.dart'
    show kDoubleTapSlop, kDoubleTapTimeout, kLongPressTimeout, kTouchSlop;

/// Recognises a double tap from raw pointer events.
///
/// It is fed from a `Listener`, which never enters the gesture arena. Flutter's
/// own double-tap recognizer would hold every tap for the double-tap timeout,
/// delaying a tap handler the app put around the view; this one does not.
///
/// A tap is one finger that goes down and up quickly without moving much. A
/// second finger at any moment cancels it. Two taps close together in time and
/// place are a double tap. Times are the pointer events' own timestamps, so
/// tests can drive it without a clock.
class DoubleTapDetector {
  int? _pointer;
  Offset _downPosition = Offset.zero;
  Duration _downTime = Duration.zero;
  bool _tapStillPossible = false;
  int _fingersDown = 0;

  Offset? _lastTapPosition;
  Duration? _lastTapTime;

  void pointerDown(int pointer, Offset position, Duration time) {
    _fingersDown++;
    if (_fingersDown > 1) {
      // Two fingers are a pinch, not a tap, and break a tap in progress.
      _tapStillPossible = false;
      _forgetLastTap();
      return;
    }
    _pointer = pointer;
    _downPosition = position;
    _downTime = time;
    _tapStillPossible = true;
  }

  void pointerMove(int pointer, Offset position) {
    if (pointer == _pointer && (position - _downPosition).distance > kTouchSlop) {
      _tapStillPossible = false;
      _forgetLastTap(); // a drag between two taps is not a double tap
    }
  }

  /// Returns true when this lift completes a double tap.
  bool pointerUp(int pointer, Offset position, Duration time) {
    if (_fingersDown > 0) {
      _fingersDown--;
    }
    if (pointer != _pointer) {
      return false;
    }
    _pointer = null;
    final wasTap =
        _tapStillPossible &&
        (position - _downPosition).distance <= kTouchSlop &&
        time - _downTime <= kLongPressTimeout;
    _tapStillPossible = false;
    if (!wasTap) {
      _forgetLastTap();
      return false;
    }

    final lastTime = _lastTapTime;
    final lastPosition = _lastTapPosition;
    if (lastTime != null &&
        lastPosition != null &&
        time - lastTime <= kDoubleTapTimeout &&
        (position - lastPosition).distance <= kDoubleTapSlop) {
      _forgetLastTap();
      return true;
    }
    _lastTapTime = time;
    _lastTapPosition = position;
    return false;
  }

  /// The system took the pointer away (a call, a gesture from the edge).
  void pointerCancel(int pointer) {
    if (_fingersDown > 0) {
      _fingersDown--;
    }
    if (pointer == _pointer) {
      _pointer = null;
    }
    _tapStillPossible = false;
    _forgetLastTap();
  }

  void _forgetLastTap() {
    _lastTapTime = null;
    _lastTapPosition = null;
  }
}
