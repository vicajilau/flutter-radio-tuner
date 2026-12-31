import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/models/station_model.dart';
import 'package:las_fuesas/ui/screens/home_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_platforms.dart';

class _LibraryRepository extends FakeRepository {
  @override
  Future<List<Station>> getPopularStations({bool forceRefresh = false}) async =>
      [testStation];
  @override
  Future<List<String>> getPopularTags({bool forceRefresh = false}) async => [
    'pop',
    'rock',
  ];
  @override
  Future<List<Station>> getFavorites() async => [testStation];
  @override
  Future<List<Station>> getHistory() async => [testStation];
}

/// The color of every text and icon on screen, in paint order.
List<String> _colors(WidgetTester tester) => [
  for (final text in tester.widgetList<RichText>(find.byType(RichText)))
    '${text.text.toPlainText()} ${text.text.style?.color}',
];

void main() {
  for (final from in Brightness.values) {
    testWidgets('home repaints every text when leaving ${from.name} mode', (
      tester,
    ) async {
      final to = from == Brightness.dark ? Brightness.light : Brightness.dark;
      final repository = _LibraryRepository();
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      Future<void> open(Brightness brightness, Key key) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        await tester.pumpWidget(
          ProviderScope(
            key: key,
            overrides: [
              stationRepositoryProvider.overrideWithValue(repository),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await open(to, UniqueKey());
      final fresh = _colors(tester);

      final key = UniqueKey();
      await open(from, key);
      tester.platformDispatcher.platformBrightnessTestValue = to;
      await tester.pumpAndSettle();

      expect(_colors(tester), fresh);
    });
  }
}
