import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/repositories/station_repository.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/models/station_model.dart';
import 'package:las_fuesas/providers/browser_provider.dart';
import 'package:las_fuesas/ui/widgets/home/explore_stations.dart';
import 'package:material_ui/material_ui.dart';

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
  Future<List<Station>> getHistory() async => [];
  @override
  Future<List<Station>> searchStations({
    String? query,
    String? tag,
    String? countryCode,
  }) async => [];
}

void main() {
  testWidgets('search title fits a narrow screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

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
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: Scaffold(
            body: CustomScrollView(
              slivers: [ExploreSectionTitle(onReset: () {})],
            ),
          ),
        ),
      ),
    );
    await container.read(browserProvider.notifier).search(query: 'jazz');
    await tester.pumpAndSettle();

    expect(find.text('Resultados de búsqueda'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
