import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Build-time configuration, passed with `--dart-define-from-file=config/env.json`.
///
/// Everything here ends up readable inside the APK, so only public values belong
/// here: never a storage access key or any other secret.
class Env {
  const Env({
    this.storagePublicBaseUrl = const String.fromEnvironment('S3_PUBLIC_BASE_URL'),
    this.googleWebClientId = const String.fromEnvironment('GOOGLE_WEB_CLIENT_ID'),
    this.vuforiaLicenseKey = const String.fromEnvironment('VUFORIA_LICENSE_KEY'),
  });

  /// Public URL prefix used to read files.
  final String storagePublicBaseUrl;

  final String googleWebClientId;

  /// Empty when AR is not configured for this build.
  final String vuforiaLicenseKey;
}

final envProvider = Provider<Env>((ref) => const Env());
