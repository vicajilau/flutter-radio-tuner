import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:las_fuesas/core/services/favorites_service.dart';
import 'package:las_fuesas/core/services/history_service.dart';
import 'package:las_fuesas/core/services/hive_service.dart';
import 'package:las_fuesas/models/station_model.dart';

Station _station(String id) =>
    Station.fromJson({'stationuuid': id, 'name': 'Radio $id'});

List<String> _ids(List<Station> stations) => [
  for (final station in stations) station.stationuuid,
];

void main() {
  late Directory directory;
  late HiveService hive;

  Future<void> openBoxes() async {
    Hive.init(directory.path);
    await Hive.openBox<String>(HiveService.favoritesBoxName);
    await Hive.openBox<String>(HiveService.historyBoxName);
  }

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('las_fuesas');
    hive = HiveService();
    await openBoxes();
  });

  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  /// As after closing the app and opening it again.
  Future<void> restart() async {
    await Hive.close();
    await openBoxes();
  }

  group('favorites', () {
    test('are kept in the order they were added', () async {
      final favorites = HiveFavoritesService(hive);
      await favorites.addFavorite(_station('b'));
      await favorites.addFavorite(_station('a'));
      await restart();

      expect(_ids(await favorites.getFavorites()), ['b', 'a']);
    });

    test('keep the order chosen by dragging', () async {
      final favorites = HiveFavoritesService(hive);
      await favorites.saveFavorites([_station('c'), _station('a')]);
      await restart();

      expect(_ids(await favorites.getFavorites()), ['c', 'a']);
    });

    test('saved without a position stay ahead of the new ones', () async {
      for (final id in ['b', 'a']) {
        await hive.putFavorite(id, jsonEncode(_station(id).toJson()));
      }
      final favorites = HiveFavoritesService(hive);
      await favorites.addFavorite(_station('0'));
      // Adding it again does not move it.
      await favorites.addFavorite(_station('a'));
      await restart();

      expect(_ids(await favorites.getFavorites()).last, '0');
    });

    test('can be removed, and damaged entries are skipped', () async {
      final favorites = HiveFavoritesService(hive);
      await favorites.addFavorite(_station('a'));
      await favorites.addFavorite(_station('b'));
      await hive.putFavorite('broken', 'not json');

      await favorites.removeFavorite('a');

      expect(_ids(await favorites.getFavorites()), ['b']);
    });
  });

  group('history', () {
    test('has the latest first, once, and at most fifteen', () async {
      final history = HiveHistoryService(hive);
      for (var i = 0; i < 20; i++) {
        await history.addHistory(_station('$i'));
      }
      await history.addHistory(_station('10'));
      await restart();

      final ids = _ids(await history.getHistory());
      expect(ids.take(3), ['10', '19', '18']);
      expect(ids, hasLength(15));
      expect(ids.toSet(), hasLength(15));
    });

    test('is empty when the stored value is damaged', () async {
      await hive.putHistoryValue('history_list', 'not json');

      expect(await HiveHistoryService(hive).getHistory(), isEmpty);
    });
  });

  test('moves the choices out of the cache, once', () async {
    await Hive.openBox<String>(HiveService.cacheBoxName);
    await Hive.openBox<String>(HiveService.settingsBoxName);
    await hive.putCacheValue('selected_country', 'ES:Spain');
    await hive.putCacheValue('volume_rain', '0.4');
    await hive.putCacheValue('saved_mixes', '[]');
    await hive.putCacheValue('popular', 'a response');

    await hive.moveSettingsOutOfCache();

    expect(hive.getSettingValue('selected_country'), 'ES:Spain');
    expect(hive.getSettingValue('volume_rain'), '0.4');
    expect(hive.getSettingValue('saved_mixes'), '[]');
    expect(hive.getCacheValue('volume_rain'), isNull);
    expect(hive.getCacheValue('popular'), 'a response');

    // What was chosen afterwards is not overwritten by an old leftover.
    await hive.putSettingValue('volume_rain', '0.9');
    await hive.putCacheValue('volume_rain', '0.1');
    await hive.moveSettingsOutOfCache();
    expect(hive.getSettingValue('volume_rain'), '0.9');
  });
}
