import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/ui/widgets/home/info_button.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the info button tells about the app and its privacy', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: InfoButton()),
      ),
    );

    await tester.tap(find.byType(InfoButton));
    await tester.pumpAndSettle();

    expect(find.text('A village in Soria, Spain'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Privacy policy'), 100);
    expect(find.text('Privacy policy'), findsOneWidget);
  });
}
