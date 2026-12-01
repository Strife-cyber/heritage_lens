import 'package:vector_math/vector_math_64.dart';

/// Where something sits relative to its parent: a position, an orientation and
/// a uniform scale. Distances are in meters.
///
/// Used both for a model's offset from its target and for a target's pose.
final class ArTransform {
  /// Creates a transform. Omitted values mean "no change": no offset, no
  /// rotation, scale 1. The vectors are copied, so later changes to the
  /// arguments do not affect this object.
  ArTransform({Vector3? translation, Quaternion? rotation, this.scale = 1})
    : translation = translation?.clone() ?? Vector3.zero(),
      rotation = rotation?.clone() ?? Quaternion.identity();

  /// The transform that changes nothing.
  ArTransform.identity() : this();

  /// Offset in meters, in the parent's space.
  final Vector3 translation;

  /// Orientation as a unit quaternion.
  final Quaternion rotation;

  /// Uniform scale factor.
  final double scale;

  @override
  bool operator ==(Object other) =>
      other is ArTransform &&
      other.translation == translation &&
      other.rotation == rotation &&
      other.scale == scale;

  @override
  int get hashCode => Object.hash(translation, rotation, scale);

  @override
  String toString() => 'ArTransform(translation: $translation, rotation: $rotation, scale: $scale)';
}
