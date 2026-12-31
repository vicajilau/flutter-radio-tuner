import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/models/station_model.dart';
import 'package:las_fuesas/providers/playback_provider.dart';
import 'package:las_fuesas/ui/widgets/common/playback_badge.dart';
import 'package:material_ui/material_ui.dart';

class _FakePlayback extends Playback {
  _FakePlayback(this.initial);
  final PlaybackState initial;

  @override
  PlaybackState build() => initial;
}

final _station = Station.fromJson({'stationuuid': 'abc', 'name': 'Test Radio'});

void main() {
  Future<void> show(
    WidgetTester tester,
    PlaybackState state, {
    String stationuuid = 'abc',
  }) => tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [playbackProvider.overrideWith(() => _FakePlayback(state))],
      child: MaterialApp(
        home: Center(
          child: PlaybackBadge(
            stationuuid: stationuuid,
            borderRadius: BorderRadius.circular(8),
            child: const SizedBox.square(dimension: 56),
          ),
        ),
      ),
    ),
  );

  testWidgets('marks only the current station', (tester) async {
    await show(
      tester,
      PlaybackState(currentStation: _station),
      stationuuid: 'other',
    );

    expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
  });

  testWidgets('tells paused, loading and playing apart', (tester) async {
    await show(tester, PlaybackState(currentStation: _station));
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

    await show(
      tester,
      PlaybackState(currentStation: _station, isBuffering: true),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await show(
      tester,
      PlaybackState(currentStation: _station, isPlaying: true),
    );
    expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(AnimatedBuilder), findsWidgets);
  });
}
