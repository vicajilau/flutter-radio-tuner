import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../models/country.dart';
import '../../models/json.dart';
import '../../models/station_model.dart';
import '../default_tags.dart';
import 'hive_service.dart';
import 'mirror_client.dart';
import 'response_cache.dart';

/// Operations of the Radio Browser API used by the app.
abstract class ApiService {
  Future<void> initialize();
  Future<List<Station>> getTopStations({int limit, bool forceRefresh});
  Future<List<Station>> searchStations({
    String? name,
    String? countryCode,
    String? tag,
    int limit,
    int offset,
  });
  Future<List<String>> getTopTags({int limit, bool forceRefresh});
  Future<List<Country>> getTopCountries({int limit});
  Future<List<Station>> getCachedTopStations({int limit});
  Future<List<String>> getCachedTopTags({int limit});
}

/// [ApiService] over HTTP. Popular stations, tags and countries are cached in
/// memory and on disk, and old copies are used when the network fails.
class DioApiService implements ApiService {
  DioApiService(HiveService hiveService, {Dio? client})
    : _disk = ResponseCache(hiveService),
      _server = MirrorClient(client ?? _defaultClient());

  static Dio _defaultClient() => Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {'User-Agent': 'LasFuesas/1.0.0 (com.vicajilau.lasfuesas)'},
    ),
  );

  /// How long a response is used without asking again.
  static const _freshFor = Duration(minutes: 5);

  /// How long a response is still better than nothing.
  static const _usableFor = Duration(days: 30);

  final ResponseCache _disk;
  final MirrorClient _server;
  final Map<String, ({DateTime stored, List<Object> items})> _memory = {};

  @override
  Future<void> initialize() => _server.discoverServers();

  @override
  Future<List<Station>> getTopStations({
    int limit = 40,
    bool forceRefresh = false,
  }) async {
    final key = 'top_stations_$limit';
    final stations = await _cached(
      key,
      forceRefresh: forceRefresh,
      decode: _decodeStation,
      encode: (station) => station.toJson(),
      fetch: () => _server.getList(
        '/json/stations/topclick/$limit',
        (items) => items.map(_decodeStation).toList(),
      ),
    );
    return stations;
  }

  @override
  Future<List<Station>> searchStations({
    String? name,
    String? countryCode,
    String? tag,
    int limit = 50,
    int offset = 0,
  }) {
    // Searches are not cached, to keep their results current.
    final trimmedName = name?.trim() ?? '';
    final trimmedTag = tag?.trim() ?? '';

    return _server.getList(
      '/json/stations/search',
      (items) => items.map(_decodeStation).toList(),
      query: {
        'limit': limit,
        if (offset > 0) 'offset': offset,
        'hidebroken': 'true',
        'order': 'clickcount',
        'reverse': 'true',
        if (trimmedName.isNotEmpty) 'name': trimmedName,
        if (countryCode != null && countryCode.isNotEmpty)
          'countrycode': countryCode,
        if (trimmedTag.isNotEmpty) 'tag': trimmedTag,
      },
    );
  }

  @override
  Future<List<String>> getTopTags({
    int limit = 15,
    bool forceRefresh = false,
  }) async {
    try {
      return await _cached(
        'top_tags_$limit',
        forceRefresh: forceRefresh,
        decode: _decodeTag,
        encode: (tag) => tag,
        fetch: () => _server.getList(
          '/json/tags',
          (items) => [
            for (final item in items)
              if (item case {'name': final String name} when name.length > 2)
                name,
          ],
          query: {
            'limit': limit,
            'order': 'stationcount',
            'reverse': 'true',
            'hidebroken': 'true',
          },
        ),
      );
    } catch (e) {
      debugPrint('Error fetching tags: $e');
      return defaultTags;
    }
  }

  @override
  Future<List<Country>> getTopCountries({int limit = 15}) async {
    try {
      return await _cached(
        'top_countries_$limit',
        decode: _decodeCountry,
        encode: (country) => {'name': country.name, 'code': country.code},
        fetch: () => _server.getList(
          '/json/countries',
          (items) => [
            for (final item in items)
              if (item
                  case {
                    'name': final String name,
                    'iso_3166_1': final String code,
                  }
                  when name.isNotEmpty)
                Country(name: name, code: code),
          ],
          query: {'limit': limit, 'order': 'stationcount', 'reverse': 'true'},
        ),
      );
    } catch (e) {
      debugPrint('Error fetching countries: $e');
      return [];
    }
  }

  @override
  Future<List<Station>> getCachedTopStations({int limit = 40}) async =>
      _disk.read(
        'top_stations_$limit',
        maxAge: _usableFor,
        decode: _decodeStation,
      ) ??
      [];

  @override
  Future<List<String>> getCachedTopTags({int limit = 15}) async =>
      _disk.read('top_tags_$limit', maxAge: _usableFor, decode: _decodeTag) ??
      [];

  /// The list stored under [key] while it is fresh, and otherwise the one
  /// given by [fetch]. If that fails, an old copy is used when there is one.
  Future<List<T>> _cached<T extends Object>(
    String key, {
    required Future<List<T>> Function() fetch,
    required T Function(Object? item) decode,
    required Object Function(T item) encode,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh) {
      final memory = _memory[key];
      if (memory != null &&
          DateTime.now().difference(memory.stored) <= _freshFor) {
        return memory.items.cast<T>();
      }

      final disk = _disk.read(key, maxAge: _freshFor, decode: decode);
      if (disk != null) {
        _memory[key] = (stored: DateTime.now(), items: disk);
        return disk;
      }
    }

    try {
      final items = await fetch();
      _memory[key] = (stored: DateTime.now(), items: items);
      await _disk.write(key, items.map(encode).toList());
      return items;
    } catch (e) {
      debugPrint('Request for $key failed, looking for an old copy: $e');
      final old = _disk.read(key, maxAge: _usableFor, decode: decode);
      if (old != null) return old;
      rethrow;
    }
  }

  static Station _decodeStation(Object? item) =>
      Station.fromJson(item! as JsonMap);

  static String _decodeTag(Object? item) => item! as String;

  static Country _decodeCountry(Object? item) {
    final json = item! as JsonMap;
    return Country(
      name: json['name']! as String,
      code: json['code']! as String,
    );
  }
}
