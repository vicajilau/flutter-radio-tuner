import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/models/station_model.dart';
import 'package:las_fuesas/providers/playback_provider.dart';
import 'package:las_fuesas/ui/screens/player_screen.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_repository.dart';

final _station = Station.fromJson({
  'stationuuid': 'abc',
  'name': 'Pulse 102.7 FM (The Hits)',
  'country': 'Spain',
  'countrycode': 'ES',
  'codec': 'MP3',
  'bitrate': 192,
});

class _FakePlayback extends Playback {
  _FakePlayback(this.initial);
  final PlaybackState initial;

  @override
  PlaybackState build() => initial;
}

void main() {
  Future<void> show(
    WidgetTester tester, {
    String? track,
    Size size = const Size(320, 640),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          stationRepositoryProvider.overrideWithValue(FakeRepository()),
          playbackProvider.overrideWith(
            () => _FakePlayback(
              PlaybackState(currentStation: _station, currentTrackTitle: track),
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.4)),
            child: child!,
          ),
          home: const PlayerScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('shows the song and its artist above the station', (
    tester,
  ) async {
    await show(tester, track: 'Mercer & 4B - Bounce');

    expect(find.text('Bounce'), findsOneWidget);
    expect(find.text('Mercer & 4B'), findsOneWidget);
    expect(find.text('Pulse 102.7 FM (The Hits)'), findsOneWidget);
    expect(find.text('MP3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the station when no song is sent', (tester) async {
    await show(tester);

    expect(find.text('Pulse 102.7 FM (The Hits)'), findsOneWidget);
    expect(find.text('España'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the controls on screen with a long title', (tester) async {
    // A tall phone, without what the status and navigation bars take.
    await show(
      tester,
      size: const Size(393, 790),
      track: 'A very long title that does not fit on a single line at all',
    );

    final button = find.ancestor(
      of: find.byIcon(Icons.play_arrow),
      matching: find.byType(Container),
    );
    expect(tester.getBottomLeft(button.first).dy, lessThanOrEqualTo(790));
  });

  testWidgets('tells when the station has no web page', (tester) async {
    await show(tester, size: const Size(393, 790));

    await tester.tap(find.byIcon(Icons.language));
    await tester.pump();

    expect(
      find.text('No hay sitio web disponible para esta emisora.'),
      findsOneWidget,
    );
  });
}
