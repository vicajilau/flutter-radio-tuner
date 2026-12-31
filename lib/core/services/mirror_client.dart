import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// HTTP client of the Radio Browser network, which has several equivalent
/// servers. A request that fails is tried again on the next one.
class MirrorClient {
  MirrorClient(this._dio);

  final Dio _dio;

  List<String> _servers = [
    'de1.api.radio-browser.info',
    'fr1.api.radio-browser.info',
    'nl1.api.radio-browser.info',
    'at1.api.radio-browser.info',
  ];
  int _current = 0;

  String get _baseUrl => 'https://${_servers[_current]}';

  /// Asks which servers are active. The known ones are kept if that fails.
  Future<void> discoverServers() async {
    try {
      final servers = await _get(
        'https://all.api.radio-browser.info/json/servers',
      );
      final names = [
        for (final server in servers)
          if (server case {'name': final String name}) name,
      ]..shuffle();
      if (names.isEmpty) return;

      _servers = names;
      _current = 0;
      debugPrint(
        'Resolved ${names.length} active Radio Browser API servers. '
        'Starting with: $_baseUrl',
      );
    } catch (e) {
      debugPrint(
        'Failed to resolve active servers list, falling back to default '
        'mirrors. Error: $e',
      );
    }
  }

  /// Gets the list at [path] and gives it to [parse]. An answer that cannot be
  /// parsed counts as a failure of the server.
  Future<T> getList<T>(
    String path,
    T Function(List<Object?> items) parse, {
    Map<String, Object>? query,
  }) async {
    final maxAttempts = _servers.length.clamp(1, 5);

    for (var attempt = 1; ; attempt++) {
      try {
        return parse(await _get('$_baseUrl$path', query: query));
      } catch (e) {
        debugPrint(
          'Request failed using $_baseUrl. '
          'Attempt $attempt of $maxAttempts. Error: $e',
        );
        if (attempt >= maxAttempts) rethrow;

        _current = (_current + 1) % _servers.length;
        debugPrint('Falling back to next server: $_baseUrl');
      }
    }
  }

  Future<List<Object?>> _get(String url, {Map<String, Object>? query}) async {
    final response = await _dio.get<Object?>(url, queryParameters: query);
    final data = response.data;
    if (response.statusCode == 200 && data is List<Object?>) return data;

    throw DioException(
      requestOptions: response.requestOptions,
      response: response,
      type: DioExceptionType.badResponse,
    );
  }
}
