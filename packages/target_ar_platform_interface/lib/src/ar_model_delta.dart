/// One touch step on a shown model: how much to scale, turn and move it.
///
/// The platform keeps the model's current offset and applies each step to it,
/// in this order: scale, turn, move. Omitted values change nothing.
final class ArModelDelta {
  const ArModelDelta({
    this.scaleBy = 1,
    this.rotateByRadians = 0,
    this.moveXPixels = 0,
    this.moveYPixels = 0,
  });

  /// Multiplies the model's scale. The platform keeps the result between 0.1
  /// and 10 times the scale the app declared.
  final double scaleBy;

  /// Turns the model in place about the target's up axis; positive is
  /// counter-clockwise seen from above.
  final double rotateByRadians;

  /// How far the model follows a finger on screen, in physical pixels (+X
  /// right, +Y down). The platform slides it in the plane parallel to the
  /// target.
  final double moveXPixels;
  final double moveYPixels;

  /// Whether this step changes nothing.
  bool get isNoChange =>
      scaleBy == 1 && rotateByRadians == 0 && moveXPixels == 0 && moveYPixels == 0;

  @override
  bool operator ==(Object other) =>
      other is ArModelDelta &&
      other.scaleBy == scaleBy &&
      other.rotateByRadians == rotateByRadians &&
      other.moveXPixels == moveXPixels &&
      other.moveYPixels == moveYPixels;

  @override
  int get hashCode => Object.hash(scaleBy, rotateByRadians, moveXPixels, moveYPixels);

  @override
  String toString() =>
      'ArModelDelta(scaleBy: $scaleBy, rotateByRadians: $rotateByRadians, '
      'move: ($moveXPixels, $moveYPixels) px)';
}
