import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/models/station_model.dart';
import 'package:las_fuesas/providers/browser_provider.dart';
import 'package:las_fuesas/ui/widgets/library/library_sections.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_platforms.dart';

Station _station(String name) =>
    Station.fromJson({'stationuuid': name, 'name': name});

class _Repository extends FakeRepository {
  @override
  Future<List<Station>> getFavorites() async => List.of(favorites);

  final favorites = <Station>[];

  @override
  Future<void> addFavorite(Station station) async => favorites.add(station);

  @override
  Future<void> removeFavorite(String stationuuid) async =>
      favorites.removeWhere((s) => s.stationuuid == stationuuid);

  @override
  Future<void> saveHistory(List<Station> stations) async {
    history
      ..clear()
      ..addAll(stations);
  }
}

void main() {
  late _Repository repository;

  Future<void> pumpLibrary(WidgetTester tester) async {
    repository = _Repository()
      ..history.addAll([_station('One'), _station('Two'), _station('Three')]);
    final container = ProviderContainer(
      overrides: [stationRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: LibrarySections()),
        ),
      ),
    );
    container.read(browserProvider);
    await tester.pumpAndSettle();
  }

  List<String> stored() => [for (final s in repository.history) s.name];

  testWidgets('holding a recent station offers to remove it', (tester) async {
    await pumpLibrary(tester);

    await tester.longPress(find.text('Two'));
    await tester.pumpAndSettle();
    expect(stored(), ['One', 'Two', 'Three']);

    await tester.tap(find.text('Quitar de recientes'));
    await tester.pumpAndSettle();
    expect(find.text('Two'), findsNothing);
    expect(stored(), ['One', 'Three']);
  });

  testWidgets('the favorite option tells what it will do', (tester) async {
    await pumpLibrary(tester);

    await tester.longPress(find.text('Two'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Añadir a favoritas'));
    await tester.pumpAndSettle();
    expect([for (final s in repository.favorites) s.name], ['Two']);

    // It is now among the favorites too; the recent one comes after them.
    await tester.longPress(find.text('Two').last);
    await tester.pumpAndSettle();
    expect(find.text('Añadir a favoritas'), findsNothing);
    await tester.tap(find.text('Quitar de favoritas'));
    await tester.pumpAndSettle();
    expect(repository.favorites, isEmpty);
    expect(stored(), ['One', 'Two', 'Three']);
  });
}
