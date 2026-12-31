import 'dart:convert';

import '../../models/json.dart';
import '../../models/station_model.dart';
import 'hive_service.dart';

/// Interface for the playback history service.
/// Declares methods to retrieve, add and replace recently played stations.
abstract class HistoryService {
  Future<List<Station>> getHistory();
  Future<void> addHistory(Station station);
  Future<void> saveHistory(List<Station> stations);
}

/// Hive-backed implementation of [HistoryService]
/// for persistent storage of user's recently played radio stations.
class HiveHistoryService implements HistoryService {
  HiveHistoryService(this._hiveService);

  static const String _historyKey = 'history_list';
  static const int _maxHistoryCount = 15;

  final HiveService _hiveService;

  /// Get the list of recently played stations.
  @override
  Future<List<Station>> getHistory() async {
    final historyJsonStr = _hiveService.getHistoryValue(_historyKey);
    if (historyJsonStr == null) return [];

    try {
      final decodedList = jsonDecode(historyJsonStr) as List<Object?>;
      return decodedList
          .map((json) => Station.fromJson(json! as JsonMap))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Add a station to playback history, moving it to the top or adding it.
  @override
  Future<void> addHistory(Station station) async {
    final history = await getHistory();

    // Remove if already in history to move to top
    history.removeWhere((s) => s.stationuuid == station.stationuuid);

    // Insert at index 0 (most recent)
    history.insert(0, station);

    // Limit the history count
    if (history.length > _maxHistoryCount) {
      history.removeRange(_maxHistoryCount, history.length);
    }

    await saveHistory(history);
  }

  /// Replace the whole history, most recent first.
  @override
  Future<void> saveHistory(List<Station> stations) async {
    final encoded = jsonEncode(stations.map((s) => s.toJson()).toList());
    await _hiveService.putHistoryValue(_historyKey, encoded);
  }
}
