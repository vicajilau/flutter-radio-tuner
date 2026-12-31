import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/di/di_providers.dart';
import '../core/repositories/station_repository.dart';
import '../models/station_model.dart';

part 'history_provider.g.dart';

/// The recently played stations, latest first.
@Riverpod(keepAlive: true)
class History extends _$History {
  late final StationRepository _repository;

  @override
  List<Station> build() {
    _repository = ref.watch(stationRepositoryProvider);
    Future.microtask(_load);
    return const [];
  }

  /// Records that [station] has been played.
  Future<void> add(Station station) async {
    try {
      await _repository.addHistory(station);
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
      await _repository.saveHistory(state);
    } catch (e) {
      debugPrint('Error saving history: $e');
    }
  }

  Future<void> _load() async {
    try {
      final history = await _repository.getHistory();
      if (ref.mounted) state = history;
    } catch (e) {
      debugPrint('Error fetching history: $e');
    }
  }
}
