import 'package:flutter/widgets.dart';
import 'app_localizations.dart';
import 'app_localizations_en.dart';

export 'app_localizations.dart';

/// Follow the first English preference; preserve British copy for other regions
/// and devices without an English preference. Account country is independent.
Locale resolveEnglishLocale(
    List<Locale>? preferred, Iterable<Locale> supported) {
  for (final locale in preferred ?? const <Locale>[]) {
    if (locale.languageCode == 'en') {
      return Locale('en', locale.countryCode == 'US' ? 'US' : 'GB');
    }
  }
  return const Locale('en', 'GB');
}

final britishEnglish = AppLocalizationsEnGb();

extension FlixieLocalization on BuildContext {
  /// The fallback supports isolated widgets outside the application shell.
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ??
      AppLocalizationsEnGb();
}
