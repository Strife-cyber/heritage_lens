/// How the camera focuses.
enum FocusMode { triggerAuto, continuousAuto, infinity, macro, fixed }

/// How often target poses are sent to Dart.
enum PoseUpdates { off, throttled, everyFrame }

/// The size and orientation of the view the AR picture is drawn into.
final class ArViewGeometry {
  const ArViewGeometry({
    required this.widthPixels,
    required this.heightPixels,
    required this.pixelRatio,
    required this.rotationDegrees,
  });

  /// Physical pixels, not logical pixels.
  final int widthPixels;
  final int heightPixels;

  /// Physical pixels per logical pixel.
  final double pixelRatio;

  /// Display rotation: 0, 90, 180 or 270.
  final int rotationDegrees;

  @override
  bool operator ==(Object other) =>
      other is ArViewGeometry &&
      other.widthPixels == widthPixels &&
      other.heightPixels == heightPixels &&
      other.pixelRatio == pixelRatio &&
      other.rotationDegrees == rotationDegrees;

  @override
  int get hashCode => Object.hash(widthPixels, heightPixels, pixelRatio, rotationDegrees);

  @override
  String toString() =>
      'ArViewGeometry(${widthPixels}x$heightPixels px, ratio $pixelRatio, rotation $rotationDegrees)';
}

/// A created view: its id, and the id of the Flutter texture its picture is
/// drawn into (shown with a `Texture` widget).
final class ArViewHandle {
  const ArViewHandle({required this.viewId, required this.textureId});

  final int viewId;
  final int textureId;

  @override
  bool operator ==(Object other) =>
      other is ArViewHandle && other.viewId == viewId && other.textureId == textureId;

  @override
  int get hashCode => Object.hash(viewId, textureId);

  @override
  String toString() => 'ArViewHandle(viewId: $viewId, textureId: $textureId)';
}
