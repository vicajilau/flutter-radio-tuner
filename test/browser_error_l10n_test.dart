import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/providers/browser_provider.dart';
import 'package:las_fuesas/ui/extensions/browser_error_l10n.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('every error is translated to each supported language', () {
    final english = lookupAppLocalizations(const Locale('en'));
    final spanish = lookupAppLocalizations(const Locale('es'));

    for (final error in BrowserError.values) {
      expect(error.message(spanish), isNot(error.message(english)));
    }
  });
}
