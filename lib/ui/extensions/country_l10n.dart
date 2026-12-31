import 'package:material_ui/material_ui.dart';

import '../../l10n/country_names_es.dart';

/// Names countries in the language of the app.
extension CountryL10n on BuildContext {
  /// The name of the country with this ISO [code]. The directory gives English
  /// names, so [fallback] is that name and is used for any other language.
  String countryName(String code, String fallback) {
    if (Localizations.localeOf(this).languageCode != 'es') return fallback;
    return countryNamesEs[code.toUpperCase()] ?? fallback;
  }
}
