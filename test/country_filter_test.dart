import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/repositories/station_repository.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/models/country.dart';
import 'package:las_fuesas/models/station_model.dart';
import 'package:las_fuesas/providers/browser_provider.dart';
import 'package:las_fuesas/ui/widgets/home/country_picker.dart';
import 'package:las_fuesas/ui/widgets/home/explore_stations.dart';
import 'package:material_ui/material_ui.dart';

const _spain = Country(name: 'Spain', code: 'ES');

Station _station(String name) =>
    Station.fromJson({'stationuuid': name, 'name': name});

class _FakeRepository extends Fake implements StationRepository {
  final searches = <(String?, String?, String?)>[];

  /// Makes searches within a country find nothing.
  bool emptyInCountries = false;

  @override
  Future<void> initialize() async {}
  @override
  Future<List<Station>> getCachedPopularStations() async => [];
  @override
  Future<List<String>> getCachedPopularTags() async => [];
  @override
  Future<List<Station>> getPopularStations({bool forceRefresh = false}) async =>
      [_station('worldwide')];
  @override
  Future<List<String>> getPopularTags({bool forceRefresh = false}) async => [];
  @override
  Future<List<Station>> getHistory() async => [];
  @override
  Future<List<Country>> getCountries() async => const [
    Country(name: 'Germany', code: 'DE'),
    _spain,
  ];
  @override
  Future<List<Station>> searchStations({
    String? query,
    String? tag,
    String? countryCode,
  }) async {
    searches.add((query, tag, countryCode));
    return emptyInCountries && countryCode != null
        ? []
        : [_station('filtered')];
  }
}

void main() {
  late _FakeRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = _FakeRepository();
    container = ProviderContainer(
      overrides: [stationRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
  });

  BrowserState state() => container.read(browserProvider);
  Browser browser() => container.read(browserProvider.notifier);

  test('combines the country with the other filters', () async {
    state();
    await pumpEventQueue();

    await browser().selectCountry(_spain);
    await browser().search(tag: 'rock');
    await browser().clearFilters();

    expect(repository.searches, [
      (null, null, 'ES'),
      (null, 'rock', 'ES'),
      (null, null, 'ES'),
    ]);
    expect(state().country, _spain);
    expect(state().isFiltering, isFalse);

    await browser().selectCountry(null);
    expect(state().stations.single.name, 'worldwide');
  });

  test('builds the flag from the code', () {
    expect(_spain.flag, '🇪🇸');
  });

  testWidgets('picks a country from the sheet', (tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: SizedBox(height: 40, child: CountryChip()),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Todo el mundo'));
    await tester.pumpAndSettle();

    // In Spanish, without typing the accent.
    await tester.enterText(find.byType(TextField), 'espana');
    await tester.pump();
    expect(find.text('Alemania'), findsNothing);

    // The English name finds it too.
    await tester.enterText(find.byType(TextField), 'spa');
    await tester.pump();

    await tester.tap(find.text('España'));
    await tester.pumpAndSettle();

    expect(state().country, _spain);
    expect(find.text('🇪🇸 España'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('offers to search worldwide when the country has nothing', (
    tester,
  ) async {
    repository.emptyInCountries = true;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: CustomScrollView(
              slivers: [ExploreStationsList(onReset: () {})],
            ),
          ),
        ),
      ),
    );
    state();
    await tester.pumpAndSettle();
    await browser().selectCountry(_spain);
    await browser().search(query: 'bbc');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buscar en todo el mundo'));
    await tester.pump();

    expect(state().country, isNull);
    expect(state().searchQuery, 'bbc');
    expect(repository.searches.last, ('bbc', null, null));
  });
}
