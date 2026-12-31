import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/providers/night_provider.dart';
import 'package:las_fuesas/ui/screens/night_screen.dart';
import 'package:las_fuesas/ui/widgets/home/night_entrance.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_settings.dart';

/// Takes a moment to silence the radio, as the real one does.
class _Night extends Night {
  @override
  NightState build() => const NightState();

  @override
  Future<void> enter({required String title}) =>
      Future<void>.delayed(const Duration(milliseconds: 100));

  @override
  Future<void> leave() async {}
}

void main() {
  testWidgets('a second tap does not open another night screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          nightProvider.overrideWith(_Night.new),
          settingsServiceProvider.overrideWithValue(FakeSettings()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: SizedBox(
              height: 110,
              child: NightEntrance(isShown: true, children: []),
            ),
          ),
        ),
      ),
    );
    final screens = find.byType(NightScreen, skipOffstage: false);
    Future<void> arrive() async {
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(seconds: 1));
    }

    await tester.tap(find.byType(NightEntrance));
    await tester.tap(find.byType(NightEntrance));
    await arrive();
    expect(screens, findsOneWidget);

    // And it can be opened again once closed.
    await tester.tap(find.byType(BackButton));
    await arrive();
    await tester.tap(find.byType(NightEntrance));
    await arrive();
    expect(screens, findsOneWidget);
  });
}
