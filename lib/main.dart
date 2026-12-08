import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/app/app.dart';
import 'package:heritage_lens/app/bootstrap.dart';
import 'package:heritage_lens/core/analytics/analytics.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  await bootstrap();

  runApp(
    ProviderScope(
      overrides: [analyticsProvider.overrideWithValue(FirebaseAppAnalytics())],
      child: const HeritageLens(),
    ),
  );
}
