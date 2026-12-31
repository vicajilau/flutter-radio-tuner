import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/repositories/station_repository.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/models/station_model.dart';
import 'package:las_fuesas/providers/browser_provider.dart';
import 'package:las_fuesas/ui/widgets/library_sections.dart';
import 'package:material_ui/material_ui.dart';

final _station = Station.fromJson({'stationuuid': 'abc', 'name': 'Test Radio'});

class _FakeRepository extends Fake implements StationRepository {
  @override
  Future<void> initialize() async {}
  @override
  Future<List<Station>> getCachedPopularStations() async => [];
  @override
  Future<List<String>> getCachedPopularTags() async => [];
  @override
  Future<List<Station>> getPopularStations({bool forceRefresh = false}) async =>
      [];
  @override
  Future<List<String>> getPopularTags({bool forceRefresh = false}) async => [];
  @override
  Future<List<Station>> getFavorites() async => [_station];
  @override
  Future<List<Station>> getHistory() async => [_station];
  @override
  Future<List<Station>> searchStations({String? query, String? tag}) async =>
      [];
}

void main() {
  testWidgets('makes room for the results while searching', (tester) async {
    final container = ProviderContainer(
      overrides: [
        stationRepositoryProvider.overrideWithValue(_FakeRepository()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: LibrarySections()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Emisoras favoritas'), findsOneWidget);
    expect(find.text('Escuchadas recientemente'), findsOneWidget);

    await container.read(browserProvider.notifier).search(query: 'jazz');
    await tester.pumpAndSettle();
    expect(find.text('Emisoras favoritas'), findsNothing);
    expect(find.text('Escuchadas recientemente'), findsNothing);

    await container.read(browserProvider.notifier).clearFilters();
    await tester.pumpAndSettle();
    expect(find.text('Emisoras favoritas'), findsOneWidget);
    expect(find.text('Escuchadas recientemente'), findsOneWidget);
  });
}
