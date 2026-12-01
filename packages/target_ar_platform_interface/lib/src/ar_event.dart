import 'ar_error.dart';
import 'ar_transform.dart';

/// Something that happened in an AR view.
sealed class ArEvent {
  const ArEvent();
}

/// A change in whether a target is tracked: [TargetFound], [TargetLost] or
/// [TargetLimited].
sealed class TargetEvent extends ArEvent {
  const TargetEvent(this.name);

  /// The name of the target, as given in its `ImageTarget`.
  final String name;
}

/// A target became tracked.
final class TargetFound extends TargetEvent {
  const TargetFound(super.name);
}

/// A target stopped being tracked.
final class TargetLost extends TargetEvent {
  const TargetLost(super.name);
}

/// A target is tracked with reduced quality (for example partly out of view).
final class TargetLimited extends TargetEvent {
  const TargetLimited(super.name);
}

/// The pose of a tracked target, in camera space. Sent only when pose updates
/// are switched on.
final class PoseUpdated extends ArEvent {
  const PoseUpdated({required this.targetName, required this.pose});

  final String targetName;
  final ArTransform pose;
}

/// The user tapped a model.
final class NodeTapped extends ArEvent {
  const NodeTapped({required this.targetName, required this.nodeName});

  final String targetName;
  final String nodeName;
}

/// Something failed after the view was already running.
final class ErrorRaised extends ArEvent {
  const ErrorRaised(this.error);

  final ArError error;
}

/// Rendering statistics, for diagnostics.
final class FrameStats extends ArEvent {
  const FrameStats({required this.framesPerSecond, required this.frameTimeMilliseconds});

  final double framesPerSecond;
  final double frameTimeMilliseconds;
}
