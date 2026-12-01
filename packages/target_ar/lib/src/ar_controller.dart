import 'dart:ui';

import 'package:meta/meta.dart';
import 'package:target_ar_platform_interface/target_ar_platform_interface.dart';

/// Controls the `ArView` it is given to: torch, focus, tap testing and putting a
/// model back.
///
/// Create one, pass it to an `ArView`, and call its methods once the view is
/// running. Calling them before that throws a [StateError].
class ArController {
  _Attachment? _attachment;

  /// Whether an `ArView` is currently running with this controller.
  bool get isAttached => _attachment != null;

  /// Called by `ArView` when its native view exists.
  @internal
  void attach({
    required TargetArPlatform platform,
    required int viewId,
    required double pixelRatio,
  }) {
    _attachment = _Attachment(platform, viewId, pixelRatio);
  }

  /// Called by `ArView` when its native view is gone.
  @internal
  void detach() {
    _attachment = null;
  }

  /// Switches the camera torch on or off.
  Future<void> setTorch(bool on) {
    final attachment = _requireAttachment();
    return attachment.platform.setTorch(attachment.viewId, on);
  }

  /// Chooses how the camera focuses.
  Future<void> setFocusMode(FocusMode mode) {
    final attachment = _requireAttachment();
    return attachment.platform.setFocusMode(attachment.viewId, mode);
  }

  /// Asks which model is under [position], measured in the view's logical
  /// pixels from its top-left corner. The answer arrives as a `NodeTapped`
  /// event (`ArView.onNodeTapped`).
  Future<void> hitTest(Offset position) {
    final attachment = _requireAttachment();
    return attachment.platform.hitTest(
      attachment.viewId,
      position.dx * attachment.pixelRatio,
      position.dy * attachment.pixelRatio,
    );
  }

  /// Puts the model shown on the target called [targetName] back where the
  /// view's `content` declared it, undoing every scale, turn and move the user
  /// made (see `ArView.interactive`).
  Future<void> resetModel(String targetName) {
    final attachment = _requireAttachment();
    return attachment.platform.resetModel(attachment.viewId, targetName);
  }

  _Attachment _requireAttachment() {
    final attachment = _attachment;
    if (attachment == null) {
      throw StateError(
        'This ArController is not attached to a running ArView. '
        'Wait until the view has started before calling it.',
      );
    }
    return attachment;
  }
}

class _Attachment {
  _Attachment(this.platform, this.viewId, this.pixelRatio);

  final TargetArPlatform platform;
  final int viewId;
  final double pixelRatio;
}
