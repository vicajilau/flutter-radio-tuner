import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/models/station_model.dart';
import 'package:las_fuesas/providers/browser_provider.dart';

import 'support/fake_repository.dart';

Station _station(String name) =>
    Station.fromJson({'stationuuid': name, 'name': name});

/// A network that takes its time to answer the first load.
class _SlowRepository extends FakeRepository {
  final fresh = Completer<List<Station>>();

  @override
  Future<List<Station>> getCachedPopularStations() async => [
    _station('cached'),
  ];

  @override
  Future<List<Station>> getPopularStations({bool forceRefresh = false}) =>
      fresh.future;

  @override
  Future<List<Station>> searchStations({
    String? query,
    String? tag,
    String? countryCode,
  }) async => [_station('found $query')];
}

void main() {
  test('keeps what was searched while the first load arrives', () async {
    final repository = _SlowRepository();
    final container = ProviderContainer(
      overrides: [stationRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    container.read(browserProvider);
    await pumpEventQueue();

    await container.read(browserProvider.notifier).search(query: 'jazz');
    repository.fresh.complete([_station('popular')]);
    await pumpEventQueue();

    final state = container.read(browserProvider);
    expect(state.stations.single.name, 'found jazz');
    expect(state.popularStations.single.name, 'popular');
    expect(state.isLoadingData, isFalse);
  });
}
