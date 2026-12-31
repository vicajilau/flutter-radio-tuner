import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/models/station_model.dart';
import 'package:las_fuesas/providers/browser_provider.dart';
import 'package:las_fuesas/ui/widgets/library_sections.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_platforms.dart';

Station _station(String name) =>
    Station.fromJson({'stationuuid': name, 'name': name});

class _Repository extends FakeRepository {
  @override
  Future<List<Station>> getFavorites() async => [];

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

  testWidgets('holding a recent station removes it, and undo brings it back', (
    tester,
  ) async {
    await pumpLibrary(tester);

    await tester.longPress(find.text('Two'));
    await tester.pumpAndSettle();
    expect(find.text('Two'), findsNothing);
    expect(stored(), ['One', 'Three']);

    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(find.text('Two'), findsOneWidget);
    expect(stored(), ['One', 'Two', 'Three']);
  });

  testWidgets('clearing the list asks first', (tester) async {
    await pumpLibrary(tester);

    await tester.tap(find.text('Borrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(stored(), ['One', 'Two', 'Three']);

    await tester.tap(find.text('Borrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Borrar').last);
    await tester.pumpAndSettle();
    expect(stored(), isEmpty);
    expect(find.text('Recientes'), findsNothing);
  });
}
