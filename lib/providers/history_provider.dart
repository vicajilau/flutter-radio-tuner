import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/di/di_providers.dart';
import '../core/services/history_service.dart';
import '../models/station_model.dart';

part 'history_provider.g.dart';

/// The recently played stations, latest first.
@Riverpod(keepAlive: true)
class History extends _$History {
  late final HistoryService _service;

  @override
  List<Station> build() {
    _service = ref.watch(historyServiceProvider);
    Future.microtask(_load);
    return const [];
  }

  /// Records that [station] has been played.
  Future<void> add(Station station) async {
    try {
      await _service.addHistory(station);
    } catch (e) {
      debugPrint('Error saving history: $e');
    }
    await _load();
  }

  Future<void> remove(Station station) async {
    state = [
      for (final other in state)
        if (other != station) other,
    ];
    try {
      await _service.saveHistory(state);
    } catch (e) {
      debugPrint('Error saving history: $e');
    }
  }

  Future<void> _load() async {
    try {
      final history = await _service.getHistory();
      if (ref.mounted) state = history;
    } catch (e) {
      debugPrint('Error fetching history: $e');
    }
  }
}
