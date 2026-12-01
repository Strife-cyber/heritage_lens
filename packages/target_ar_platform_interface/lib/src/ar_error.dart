/// The error codes a platform implementation reports across the native
/// channel. Native code raises a platform error with one of these strings and
/// [ArError.fromPlatformCode] turns it into the matching [ArError].
abstract final class ArErrorCode {
  static const String license = 'license';
  static const String deviceUnsupported = 'deviceUnsupported';
  static const String cameraPermission = 'cameraPermission';
  static const String targetLoad = 'targetLoad';
  static const String assetLoad = 'assetLoad';
  static const String engine = 'engine';
}

/// Everything that can go wrong in `target_ar`, as one sealed family so an
/// app can handle each case with an exhaustive `switch`.
sealed class ArError implements Exception {
  const ArError(this.message);

  /// A human-readable explanation, safe to show to the app developer.
  final String message;

  /// Converts the [code] and [message] of a native platform error.
  ///
  /// A code this version does not know becomes an [EngineError] that keeps the
  /// original code in its message, so nothing is silently swallowed.
  factory ArError.fromPlatformCode(String code, String? message) {
    final text = message ?? '';
    return switch (code) {
      ArErrorCode.license => LicenseError(text),
      ArErrorCode.deviceUnsupported => DeviceNotSupported(text),
      ArErrorCode.cameraPermission => CameraPermissionDenied(text),
      ArErrorCode.targetLoad => TargetLoadError(text),
      ArErrorCode.assetLoad => AssetLoadError(text),
      ArErrorCode.engine => EngineError(text),
      _ => EngineError('Unknown native error "$code": $text'),
    };
  }

  @override
  String toString() => '$runtimeType: $message';
}

/// The Vuforia license key is missing, invalid or expired.
final class LicenseError extends ArError {
  const LicenseError(super.message);
}

/// The device cannot run the AR engine (no usable camera, unsupported GPU).
final class DeviceNotSupported extends ArError {
  const DeviceNotSupported(super.message);
}

/// The user has not granted camera permission.
final class CameraPermissionDenied extends ArError {
  const CameraPermissionDenied(super.message);
}

/// A target database or image could not be loaded.
final class TargetLoadError extends ArError {
  const TargetLoadError(super.message);
}

/// A 3D model file could not be read or parsed.
final class AssetLoadError extends ArError {
  const AssetLoadError(super.message);
}

/// The native engine failed in a way that fits none of the other cases.
final class EngineError extends ArError {
  const EngineError(super.message);
}
