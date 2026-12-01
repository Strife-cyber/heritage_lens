import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:heritage_lens/app/router.dart';
import 'package:heritage_lens/core/l10n/l10n.dart';
import 'package:heritage_lens/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class HeritageLens extends ConsumerWidget {
  const HeritageLens({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Heritage Lens',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // The first supported locale (French) is the fallback.
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
