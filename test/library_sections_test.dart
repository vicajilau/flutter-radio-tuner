import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/models/station_model.dart';
import 'package:las_fuesas/providers/browser_provider.dart';
import 'package:las_fuesas/ui/widgets/library/library_sections.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_repository.dart';

final _station = Station.fromJson({'stationuuid': 'abc', 'name': 'Test Radio'});

void main() {
  testWidgets('makes room for the results while searching', (tester) async {
    final container = ProviderContainer(
      overrides: [
        stationRepositoryProvider.overrideWithValue(
          FakeRepository()
            ..favorites = [_station]
            ..history = [_station],
        ),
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
    expect(find.text('Favoritas'), findsOneWidget);
    expect(find.text('Recientes'), findsOneWidget);

    await container.read(browserProvider.notifier).search(query: 'jazz');
    await tester.pumpAndSettle();
    expect(find.text('Favoritas'), findsNothing);
    expect(find.text('Recientes'), findsNothing);

    await container.read(browserProvider.notifier).clearFilters();
    await tester.pumpAndSettle();
    expect(find.text('Favoritas'), findsOneWidget);
    expect(find.text('Recientes'), findsOneWidget);
  });
}
