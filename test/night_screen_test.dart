import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/providers/night_provider.dart';
import 'package:las_fuesas/ui/screens/night_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_settings.dart';

class _Night extends Night {
  final toggled = <NightSound>[];
  final played = <int>[];

  @override
  void playMix(SavedMix mix) => played.add(mix.number);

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
        overrides: [
          nightProvider.overrideWith(() => night),
          settingsServiceProvider.overrideWithValue(FakeSettings()),
        ],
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

    // What is playing is saved, started again and renamed.
    await tester.tap(find.text('Guardar mezcla'));
    await tester.pump();
    await tester.tap(find.text('Mezcla 1 · ∞'));
    expect(night.played, [1]);
    await tester.longPress(find.text('Mezcla 1 · ∞'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Cambiar nombre'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), 'Siesta');
    await tester.tap(find.text('Guardar'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Siesta · ∞'), findsOneWidget);

    // The levels of what sounds are set in a sheet.
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(Slider), findsNWidgets(8));
  });
}
