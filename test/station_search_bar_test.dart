import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/models/station_model.dart';
import 'package:las_fuesas/ui/widgets/home/station_search_bar.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_repository.dart';

class _Repository extends FakeRepository {
  final searches = <String?>[];

  @override
  Future<List<Station>> searchStations({
    String? query,
    String? tag,
    String? countryCode,
  }) async {
    searches.add(query);
    return [];
  }
}

void main() {
  testWidgets('searches once the typing stops, unless the text is cleared', (
    tester,
  ) async {
    final repository = _Repository();
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [stationRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StationSearchBar(controller: controller, onReset: () {}),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'ja');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextField), 'jazz');
    await tester.pump(const Duration(milliseconds: 500));
    expect(repository.searches, ['jazz']);

    await tester.enterText(find.byType(TextField), 'rock');
    controller.clear();
    await tester.pump(const Duration(milliseconds: 500));
    expect(repository.searches, ['jazz']);
  });
}
