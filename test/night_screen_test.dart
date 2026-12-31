import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/providers/night_provider.dart';
import 'package:las_fuesas/ui/screens/night_screen.dart';
import 'package:material_ui/material_ui.dart';

class _Night extends Night {
  final toggled = <NightSound>[];

  @override
  NightState build() => const NightState();

  @override
  void toggle(NightSound sound) {
    toggled.add(sound);
    state = state.copyWith(sounds: {...state.sounds, sound});
  }
}

void main() {
  testWidgets('each part of the landscape turns its sound on', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final night = _Night();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [nightProvider.overrideWith(() => night)],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NightScreen(),
        ),
      ),
    );
    expect(find.text('Toca el paisaje para escuchar'), findsOneWidget);
    expect(find.byIcon(Icons.tune_rounded), findsNothing);

    for (final label in [
      'Viento',
      'Búhos',
      'Lluvia',
      'Truenos',
      'Arroyo',
      'Ranas',
      'Grillos',
      'Hoguera',
    ]) {
      // Near the top: the owls sit in the middle of the tree.
      final area = tester.getRect(find.bySemanticsLabel(label).first);
      await tester.tapAt(area.topCenter + const Offset(0, 20));
    }
    await tester.pump();

    expect(night.toggled, [
      NightSound.wind,
      NightSound.owls,
      NightSound.rain,
      NightSound.thunder,
      NightSound.stream,
      NightSound.frogs,
      NightSound.crickets,
      NightSound.campfire,
    ]);
    expect(find.text('Toca el paisaje para escuchar'), findsNothing);

    // The levels of what sounds are set in a sheet.
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(Slider), findsNWidgets(8));
  });
}
