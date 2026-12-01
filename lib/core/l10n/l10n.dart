import 'package:heritage_lens/core/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

export 'package:heritage_lens/core/l10n/app_localizations.dart';

/// The delegates of the app. `material_ui` ships its own Material delegates, so
/// the generated [AppLocalizations.localizationsDelegates] list is not used.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

extension LocalizedContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
