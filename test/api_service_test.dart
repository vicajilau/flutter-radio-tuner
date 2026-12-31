import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/services/api_service.dart';
import 'package:las_fuesas/core/services/hive_service.dart';

/// Answers each request with what [reply] gives for it. Null fails it.
class _Server implements HttpClientAdapter {
  Object? Function(Uri) reply = (_) => null;
  final requests = <Uri>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options.uri);
    final body = reply(options.uri);
    return ResponseBody.fromString(
      jsonEncode(body),
      body == null ? 500 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Disk extends HiveService {
  final values = <String, String>{};

  @override
  String? getCacheValue(String key) => values[key];

  @override
  Future<void> putCacheValue(String key, String value) async =>
      values[key] = value;

  /// Stores [data] as it would have been cached [age] ago.
  void seed(String key, Object data, Duration age) => values[key] = jsonEncode({
    'timestamp': DateTime.now().subtract(age).toIso8601String(),
    'data': data,
  });
}

const _jazz = {'stationuuid': '1', 'name': 'Jazz'};
const _old = Duration(days: 2);

void main() {
  late _Server server;
  late _Disk disk;
  late DioApiService api;

  setUp(() {
    server = _Server();
    disk = _Disk();
    api = DioApiService(disk, client: Dio()..httpClientAdapter = server);
  });

  group('popular stations', () {
    test('are fetched once and then come from the cache', () async {
      server.reply = (_) => [_jazz];

      final first = await api.getTopStations(limit: 5);
      await api.getTopStations(limit: 5);

      expect(first.single.name, 'Jazz');
      expect(server.requests, hasLength(1));
      expect(disk.values.keys, ['top_stations_5']);
    });

    test('are fetched again when asked to', () async {
      server.reply = (_) => [_jazz];

      await api.getTopStations(limit: 5);
      await api.getTopStations(limit: 5, forceRefresh: true);

      expect(server.requests, hasLength(2));
    });

    test('come from the disk while it is recent', () async {
      disk.seed('top_stations_5', [_jazz], const Duration(minutes: 1));

      expect((await api.getTopStations(limit: 5)).single.name, 'Jazz');
      expect(server.requests, isEmpty);
    });

    test('fall back to an old copy when every mirror fails', () async {
      disk.seed('top_stations_5', [_jazz], _old);

      expect((await api.getTopStations(limit: 5)).single.name, 'Jazz');
      expect(server.requests.map((u) => u.host).toSet(), hasLength(4));
    });

    test('fail without a copy to fall back to', () async {
      await expectLater(
        api.getTopStations(limit: 5),
        throwsA(isA<DioException>()),
      );
    });

    test('cached ones are given whatever their age, up to a month', () async {
      disk.seed('top_stations_5', [_jazz], _old);
      expect(await api.getCachedTopStations(limit: 5), hasLength(1));

      disk.seed('top_stations_5', [_jazz], const Duration(days: 31));
      expect(await api.getCachedTopStations(limit: 5), isEmpty);
    });
  });

  test('searches send only the filters in use', () async {
    server.reply = (_) => [_jazz];

    await api.searchStations(name: ' jazz ', tag: '', countryCode: 'ES');

    expect(server.requests.single.queryParameters, {
      'limit': '50',
      'hidebroken': 'true',
      'order': 'clickcount',
      'reverse': 'true',
      'name': 'jazz',
      'countrycode': 'ES',
    });
  });

  group('tags', () {
    test('leave out the empty and very short ones', () async {
      server.reply = (_) => [
        {'name': 'pop'},
        {'name': 'fm'},
        {'name': ''},
      ];

      expect(await api.getTopTags(), ['pop']);
    });

    test('fall back to an old copy, or else to the usual ones', () async {
      expect(await api.getTopTags(limit: 3), contains('Jazz'));

      disk.seed('top_tags_3', ['folk'], _old);
      expect(await api.getTopTags(limit: 3), ['folk']);
    });
  });

  group('countries', () {
    test('are read from the directory and cached', () async {
      server.reply = (_) => [
        {'name': 'Spain', 'iso_3166_1': 'ES'},
        {'name': '', 'iso_3166_1': 'XX'},
      ];

      final countries = await api.getTopCountries(limit: 3);
      await api.getTopCountries(limit: 3);

      expect(countries, hasLength(1));
      expect(server.requests, hasLength(1));
      expect(disk.values['top_countries_3'], contains('"code":"ES"'));
    });

    test('are empty when they cannot be fetched', () async {
      expect(await api.getTopCountries(limit: 3), isEmpty);
    });
  });
}
