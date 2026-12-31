import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/ui/screens/home_screen.dart';
import 'package:las_fuesas/ui/screens/splash_screen.dart';
import 'package:las_fuesas/ui/widgets/home/status_bar_scrim.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_repository.dart';

void main() {
  testWidgets('the loading illustration flies into the home header', (
    tester,
  ) async {
    Finder picture(String name) => find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName == 'assets/$name.jpg',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          stationRepositoryProvider.overrideWithValue(FakeRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SplashScreen(),
        ),
      ),
    );

    // Built with the first frame, still covered and without its header, so
    // that building it does not freeze the loading animation later.
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pump();
    expect(picture('splash'), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);

    // Halfway out, both pictures travel together.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 700));
    expect(picture('splash'), findsOneWidget);
    expect(picture('landscape'), findsNWidgets(2));
    // The shade of the status bar comes along, so it does not pop in later.
    expect(find.byType(StatusBarScrim), findsNWidgets(2));

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(picture('splash'), findsNothing);
    expect(picture('landscape'), findsOneWidget);
  });
}
