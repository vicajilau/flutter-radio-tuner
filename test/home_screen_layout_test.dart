import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/repositories/station_repository.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/models/station_model.dart';
import 'package:las_fuesas/ui/widgets/home/genre_selector.dart';
import 'package:las_fuesas/ui/widgets/library/library_sections.dart';
import 'package:las_fuesas/ui/widgets/home/station_tile.dart';
import 'package:material_ui/material_ui.dart';

final _station = Station.fromJson({
  'stationuuid': 'abc',
  'name': 'Pulse 102.7 FM (The Hits) from a very long name',
  'country': 'The United States Of America',
  'tags': 'club dance,electronic,house',
  'votes': 123456,
});

class _FakeRepository extends Fake implements StationRepository {
  @override
  Future<void> initialize() async {}
  @override
  Future<List<Station>> getCachedPopularStations() async => [];
  @override
  Future<List<String>> getCachedPopularTags() async => [];
  @override
  Future<List<Station>> getPopularStations({bool forceRefresh = false}) async =>
      [_station];
  @override
  Future<List<String>> getPopularTags({bool forceRefresh = false}) async => [
    'pop',
    'classic rock',
  ];
  @override
  Future<List<Station>> getFavorites() async => [_station];
  @override
  Future<List<Station>> getHistory() async => [_station];
}

void main() {
  testWidgets('home sections fit a narrow screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          stationRepositoryProvider.overrideWithValue(_FakeRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: Scaffold(
            body: ListView(
              children: [
                const GenreSelector(),
                const LibrarySections(),
                StationTile(station: _station),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pop'), findsOneWidget);
    expect(find.text('123456'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
