import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../models/json.dart';
import '../../models/station_model.dart';
import 'hive_service.dart';

/// Interface for the favorites local storage service.
/// Declares methods to retrieve, add, remove and reorder favorite stations.
abstract class FavoritesService {
  Future<List<Station>> getFavorites();
  Future<void> addFavorite(Station station);
  Future<void> removeFavorite(String stationuuid);
  Future<void> saveFavorites(List<Station> stations);
}

/// [FavoritesService] on top of Hive.
///
/// Hive lists its entries by key, so each one carries its position in the list.
/// Those saved before positions existed have none, and come first.
class HiveFavoritesService implements FavoritesService {
  HiveFavoritesService(this._hiveService);

  static const _positionKey = 'position';

  final HiveService _hiveService;

  @override
  Future<List<Station>> getFavorites() async => [
    for (final entry in _entries()) entry.station,
  ];

  @override
  Future<void> addFavorite(Station station) {
    final entries = _entries();
    final current = entries.indexWhere((entry) => entry.station == station);
    final last = entries.isEmpty ? -1 : entries.last.position;

    return _put(station, current < 0 ? last + 1 : entries[current].position);
  }

  @override
  Future<void> removeFavorite(String stationuuid) =>
      _hiveService.deleteFavorite(stationuuid);

  @override
  Future<void> saveFavorites(List<Station> stations) async {
    await _hiveService.clearFavorites();
    for (final (position, station) in stations.indexed) {
      await _put(station, position);
    }
  }

  /// The stored favorites in their order. Damaged entries are left out.
  List<({Station station, int position})> _entries() {
    final entries = <({Station station, int position})>[];
    for (final value in _hiveService.getFavoritesValues()) {
      try {
        final json = jsonDecode(value) as JsonMap;
        entries.add((
          station: Station.fromJson(json),
          position: json[_positionKey] as int? ?? -1,
        ));
      } catch (e) {
        debugPrint('Skipping a damaged favorite: $e');
      }
    }
    return entries..sort((a, b) => a.position.compareTo(b.position));
  }

  Future<void> _put(Station station, int position) => _hiveService.putFavorite(
    station.stationuuid,
    jsonEncode({...station.toJson(), _positionKey: position}),
  );
}
