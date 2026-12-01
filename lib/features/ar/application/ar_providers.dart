import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/core/config/env.dart';
import 'package:heritage_lens/features/artifacts/application/model_providers.dart';
import 'package:target_ar/target_ar.dart';

/// Starts the AR engine. Overridden in tests.
final arStarterProvider = Provider<Future<void> Function()>((ref) {
  final key = ref.watch(envProvider).vuforiaLicenseKey;
  return () => TargetAr.initialize(licenseKey: key);
});

/// Everything the AR view needs: a started engine and the model's URL.
final arSessionProvider = FutureProvider.autoDispose.family<Uri, String>((ref, artifactId) async {
  await ref.watch(arStarterProvider)();
  final url = await ref.watch(modelUrlProvider(artifactId).future);
  if (url == null) throw const AssetLoadError('This artifact has no 3D model');
  return Uri.parse(url);
}, retry: (_, _) => null);
