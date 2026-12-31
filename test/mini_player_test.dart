import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/providers/playback_provider.dart';
import 'package:las_fuesas/ui/widgets/home/mini_player.dart';
import 'package:las_fuesas/ui/widgets/player/sleep_timer_sheet.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_platforms.dart';
import 'support/fake_repository.dart';

/// Records what the widgets ask the player to do.
class _Playback extends Playback {
  _Playback(this.initial);

  final PlaybackState initial;
  final calls = <String>[];

  @override
  PlaybackState build() => initial;

  @override
  void togglePlay() => calls.add('toggle');

  @override
  Future<void> stopRadio() async => calls.add('stop');

  @override
  void startSleepTimer(Duration duration) =>
      calls.add('sleep ${duration.inMinutes}');

  @override
  void cancelSleepTimer() => calls.add('cancel sleep');
}

Future<_Playback> _pump(
  WidgetTester tester,
  PlaybackState state,
  Widget child,
) async {
  final playback = _Playback(state);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        playbackProvider.overrideWith(() => playback),
        stationRepositoryProvider.overrideWithValue(FakeRepository()),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pump();
  return playback;
}

void main() {
  testWidgets('is hidden with no station', (tester) async {
    await _pump(tester, PlaybackState(), const MiniPlayer());

    expect(find.byIcon(Icons.close_rounded), findsNothing);
  });

  testWidgets('shows the song, and plays and stops', (tester) async {
    final playback = await _pump(
      tester,
      PlaybackState(
        currentStation: testStation,
        isPlaying: true,
        currentTrackTitle: 'Artist - Song',
      ),
      const MiniPlayer(),
    );

    expect(find.text('Artist - Song'), findsOneWidget);
    expect(find.text('Test Radio'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.pause));
    await tester.tap(find.byIcon(Icons.close_rounded));
    expect(playback.calls, ['toggle', 'stop']);
  });

  testWidgets('tells why nothing is heard', (tester) async {
    await _pump(
      tester,
      PlaybackState(
        currentStation: testStation,
        error: PlaybackError.noInternet,
      ),
      const MiniPlayer(),
    );

    expect(find.text('Sin conexión a internet'), findsOneWidget);
    expect(find.text('Reconectando...'), findsOneWidget);
  });

  testWidgets('the sleep timer sheet tells what was chosen', (tester) async {
    for (final (label, duration) in [
      ('15m', const Duration(minutes: 15)),
      ('Cancelar', null),
    ]) {
      final chosen = <Duration?>[];
      await _pump(
        tester,
        PlaybackState(),
        SleepTimerSheet(onSelected: chosen.add),
      );

      await tester.tap(find.text(label));
      expect(chosen, [duration]);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
