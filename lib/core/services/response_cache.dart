import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../models/json.dart';
import 'hive_service.dart';

/// Responses of the API kept on disk, each with the moment it was stored.
class ResponseCache {
  ResponseCache(this._hiveService);

  final HiveService _hiveService;

  Future<void> write(String key, List<Object?> data) async {
    try {
      final entry = {
        'timestamp': DateTime.now().toIso8601String(),
        'data': data,
      };
      await _hiveService.putCacheValue(key, jsonEncode(entry));
    } catch (e) {
      debugPrint('Failed to write to persistent cache: $e');
    }
  }

  /// The items stored under [key], if they are not older than [maxAge] and
  /// [decode] understands them.
  List<T>? read<T>(
    String key, {
    required Duration maxAge,
    required T Function(Object? item) decode,
  }) {
    try {
      final stored = _hiveService.getCacheValue(key);
      if (stored == null) return null;

      final entry = jsonDecode(stored) as JsonMap;
      final timestamp = DateTime.tryParse(entry['timestamp'] as String? ?? '');
      if (timestamp == null || DateTime.now().difference(timestamp) > maxAge) {
        return null;
      }
      return (entry['data']! as List<Object?>).map(decode).toList();
    } catch (e) {
      debugPrint('Failed to read from persistent cache: $e');
      return null;
    }
  }
}
