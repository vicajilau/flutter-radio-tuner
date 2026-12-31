import 'dart:async';

import 'package:flutter_radio_tuner/core/di/di_providers.dart';
import 'package:flutter_radio_tuner/core/repositories/station_repository.dart';
import 'package:flutter_radio_tuner/models/station_model.dart';
import 'package:flutter_radio_tuner/providers/browser_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lets each test decide when, and how, every search request completes.
class _FakeRepository extends Fake implements StationRepository {
  final requests = <String, Completer<List<Station>>>{};

  @override
  Future<void> initialize() async {}
  @override
  Future<List<Station>> getCachedPopularStations() async => [];
  @override
  Future<List<String>> getCachedPopularTags() async => [];
  @override
  Future<List<Station>> getPopularStations({bool forceRefresh = false}) async =>
      [_station('popular')];
  @override
  Future<List<String>> getPopularTags({bool forceRefresh = false}) async => [];
  @override
  Future<List<Station>> getHistory() async => [];

  @override
  Future<List<Station>> searchStations({String? query, String? tag}) =>
      (requests[query!] = Completer()).future;
}

Station _station(String name) =>
    Station.fromJson({'stationuuid': name, 'name': name});

void main() {
  late _FakeRepository repository;
  late ProviderContainer container;
  late Browser browser;

  BrowserState state() => container.read(browserProvider);
  List<String> names() => state().stations.map((s) => s.name).toList();

  setUp(() async {
    repository = _FakeRepository();
    container = ProviderContainer(
      overrides: [stationRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    browser = container.read(browserProvider.notifier);
    await pumpEventQueue();
  });

  test('ignores an older response that arrives late', () async {
    final older = browser.search(query: 'ja');
    final newer = browser.search(query: 'jazz');

    repository.requests['jazz']!.complete([_station('jazz')]);
    await newer;
    repository.requests['ja']!.complete([_station('ja')]);
    await older;

    expect(names(), ['jazz']);
  });

  test('ignores an older failure that arrives late', () async {
    final older = browser.search(query: 'ja');
    final newer = browser.search(query: 'jazz');

    repository.requests['jazz']!.complete([_station('jazz')]);
    await newer;
    repository.requests['ja']!.completeError(Exception('timeout'));
    await older;

    expect(names(), ['jazz']);
    expect(state().errorMessage, isNull);
  });

  test('keeps loading while the newest search is pending', () async {
    final older = browser.search(query: 'ja');
    browser.search(query: 'jazz');

    repository.requests['ja']!.complete([_station('ja')]);
    await older;

    expect(state().isLoadingData, isTrue);
  });

  test('ignores a pending search after the filters are cleared', () async {
    final pending = browser.search(query: 'jazz');
    await browser.clearFilters();

    repository.requests['jazz']!.complete([_station('jazz')]);
    await pending;

    expect(names(), ['popular']);
  });

  test('clears the error once a later search succeeds', () async {
    final failed = browser.search(query: 'ja');
    repository.requests['ja']!.completeError(Exception('timeout'));
    await failed;
    expect(state().errorMessage, isNotNull);

    final succeeded = browser.search(query: 'jazz');
    repository.requests['jazz']!.complete([_station('jazz')]);
    await succeeded;

    expect(state().errorMessage, isNull);
  });
}
