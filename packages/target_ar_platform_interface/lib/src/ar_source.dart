/// Where a file comes from: the app's assets, a file on the device, or a URL.
///
/// Used for 3D models, target images and target databases. The platform
/// implementation turns every source into a local file before native code sees
/// it, so native only ever deals with paths.
sealed class ArSource {
  const ArSource();

  /// A file bundled in the app's Flutter assets, e.g. `assets/models/robot.glb`.
  const factory ArSource.asset(String assetPath) = AssetSource;

  /// A file already on the device.
  const factory ArSource.file(String path) = FileSource;

  /// A file to download over HTTPS.
  factory ArSource.url(Uri url) = UrlSource;
}

/// How a 3D model is named at the call site: `ModelSource.asset('robot.glb')`.
typedef ModelSource = ArSource;

/// How a target image is named at the call site: `ArImageSource.file(path)`.
typedef ArImageSource = ArSource;

final class AssetSource extends ArSource {
  const AssetSource(this.assetPath);

  final String assetPath;

  @override
  bool operator ==(Object other) => other is AssetSource && other.assetPath == assetPath;

  @override
  int get hashCode => Object.hash(AssetSource, assetPath);

  @override
  String toString() => 'ArSource.asset($assetPath)';
}

final class FileSource extends ArSource {
  const FileSource(this.path);

  final String path;

  @override
  bool operator ==(Object other) => other is FileSource && other.path == path;

  @override
  int get hashCode => Object.hash(FileSource, path);

  @override
  String toString() => 'ArSource.file($path)';
}

final class UrlSource extends ArSource {
  const UrlSource(this.url);

  final Uri url;

  @override
  bool operator ==(Object other) => other is UrlSource && other.url == url;

  @override
  int get hashCode => Object.hash(UrlSource, url);

  @override
  String toString() => 'ArSource.url($url)';
}
