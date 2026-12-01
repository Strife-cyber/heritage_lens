class StoredFile {
  const StoredFile({required this.path, required this.sizeBytes});

  final String path;
  final int sizeBytes;
}

class UploadException implements Exception {
  const UploadException(this.path, [this.cause]);

  final String path;
  final Object? cause;

  @override
  String toString() => 'UploadException: could not upload "$path": $cause';
}

abstract interface class FileUploader {
  /// Uploads the local file at [filePath] to the object key [path].
  /// [onProgress] receives values from 0.0 to 1.0.
  ///
  /// Throws an [UploadException] when the upload fails.
  Future<StoredFile> upload({
    required String path,
    required String filePath,
    required String contentType,
    void Function(double progress)? onProgress,
  });
}
