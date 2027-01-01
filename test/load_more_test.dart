import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/repositories/station_repository.dart';
import 'package:las_fuesas/core/theme/app_theme.dart';
import 'package:las_fuesas/l10n/app_localizations.dart';
import 'package:las_fuesas/models/station_model.dart';
import 'package:las_fuesas/providers/browser_provider.dart';
import 'package:las_fuesas/ui/widgets/home/next_page_footer.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_repository.dart';

Station _station(int number) =>
    Station.fromJson({'stationuuid': '$number', 'name': 'Station $number'});

List<Station> _stations(int from, int count) =>
    List.generate(count, (index) => _station(from + index));

/// Lets each test decide how every page after the popular ones arrives.
class _FakeRepository extends FakeRepository {
  _FakeRepository() {
    popular = _stations(0, popularPageSize);
  }

  final offsets = <int>[];
  var answer = Completer<List<Station>>();

  @override
  Future<List<Station>> searchStations({
    String? query,
    String? tag,
    String? countryCode,
    int offset = 0,
  }) {
    offsets.add(offset);
    return (answer = Completer()).future;
  }
}

void main() {
  late _FakeRepository repository;
  late ProviderContainer container;
  late Browser browser;

  BrowserState state() => container.read(browserProvider);

  setUp(() async {
    repository = _FakeRepository();
    container = ProviderContainer(overrides: dataOverrides(repository));
    addTearDown(container.dispose);
    browser = container.read(browserProvider.notifier);
    await pumpEventQueue();
  });

  test('adds the next page, without the stations already shown', () async {
    expect(state().nextPage, NextPage.ready);

    final loading = browser.loadMore();
    expect(state().nextPage, NextPage.loading);
    // Asking again meanwhile does nothing.
    unawaited(browser.loadMore());
    repository.answer.complete(_stations(popularPageSize - 5, searchPageSize));
    await loading;

    expect(repository.offsets, [popularPageSize]);
    expect(state().stations, hasLength(popularPageSize + searchPageSize - 5));
    expect(state().nextPage, NextPage.ready);
  });

  test('knows that a page that is not full is the last one', () async {
    final loading = browser.loadMore();
    repository.answer.complete(_stations(popularPageSize, 3));
    await loading;

    expect(state().stations, hasLength(popularPageSize + 3));
    expect(state().nextPage, NextPage.none);
  });

  test('keeps the list when a page fails, and can ask again', () async {
    final failing = browser.loadMore();
    repository.answer.completeError(Exception('timeout'));
    await failing;

    expect(state().stations, hasLength(popularPageSize));
    expect(state().nextPage, NextPage.failed);

    final retry = browser.loadMore();
    repository.answer.complete(_stations(popularPageSize, 1));
    await retry;

    expect(state().stations, hasLength(popularPageSize + 1));
  });

  test('drops a page of a list no longer shown', () async {
    final loading = browser.loadMore();
    final page = repository.answer;
    final search = browser.search(query: 'jazz');
    repository.answer.complete([_station(900)]);
    await search;
    page.complete(_stations(popularPageSize, searchPageSize));
    await loading;

    expect(state().stations, hasLength(1));
    expect(state().nextPage, NextPage.none);
  });

  testWidgets('the end of the list offers to retry', (tester) async {
    final repository = _FakeRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: dataOverrides(repository),
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, child) =>
                  ref.watch(browserProvider.select((s) => s.isInitialized))
                  ? const NextPageFooter()
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Loading more stations...'), findsOneWidget);
    repository.answer.completeError(Exception('timeout'));
    await tester.pump();

    expect(find.text('Could not load more stations'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    repository.answer.complete([_station(900)]);
    await tester.pump();

    expect(find.text('There are no more stations'), findsOneWidget);
  });
}
