import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/providers/playback_provider.dart';
import 'package:las_fuesas/ui/widgets/home/header_animals.dart';
import 'package:material_ui/material_ui.dart';

class _Playback extends Playback {
  @override
  PlaybackState build() => PlaybackState();

  void become({bool isPlaying = false, bool isBuffering = false}) =>
      state = PlaybackState(isPlaying: isPlaying, isBuffering: isBuffering);
}

Finder _picture(String name) => find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.image is AssetImage &&
      (widget.image as AssetImage).assetName == 'assets/$name.png',
);

Future<_Playback> _pump(WidgetTester tester, ThemeData theme) async {
  final playback = _Playback();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [playbackProvider.overrideWith(() => playback)],
      child: MaterialApp(
        theme: theme,
        home: const Scaffold(
          body: SizedBox(height: 150, child: HeaderAnimals()),
        ),
      ),
    ),
  );
  return playback;
}

void main() {
  testWidgets('the frogs sleep until the radio plays', (tester) async {
    final playback = await _pump(tester, AppTheme.lightTheme);

    expect(_picture('frog_sleep'), findsNWidgets(2));
    // The snoring ends on its own, so that the screen can rest.
    await tester.pumpAndSettle();
    expect(find.text('z'), findsNWidgets(4));

    playback.become(isPlaying: true);
    await tester.pump();
    // One croaks while the other takes a breath, with a note each.
    expect(_picture('frog_sing'), findsOneWidget);
    expect(_picture('frog_sit'), findsOneWidget);
    expect(find.byIcon(Icons.music_note_rounded), findsNWidgets(2));
    expect(find.text('z'), findsNothing);
    expect(tester.hasRunningAnimations, isTrue);

    playback.become(isBuffering: true);
    await tester.pumpAndSettle();
    expect(_picture('frog_sit'), findsNWidgets(2));
  });

  testWidgets('the crickets sing by night while the radio plays', (
    tester,
  ) async {
    final playback = await _pump(tester, AppTheme.darkTheme);

    expect(_picture('cricket_sleep'), findsWidgets);
    expect(find.byIcon(Icons.music_note_rounded), findsNothing);

    playback.become(isPlaying: true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byIcon(Icons.music_note_rounded), findsNWidgets(2));

    playback.become();
    await tester.pumpAndSettle();
    expect(find.text('z'), findsNWidgets(4));
    expect(find.byIcon(Icons.music_note_rounded), findsNothing);
  });
}
