import 'dart:async';
import 'dart:math' as math;

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/di/di_providers.dart';
import '../models/night_sound.dart';
import '../models/saved_mix.dart';

part 'saved_mixes_provider.g.dart';

/// The mixes of night sounds the user keeps.
@Riverpod(keepAlive: true)
class SavedMixList extends _$SavedMixList {
  @override
  List<SavedMix> build() => ref.watch(settingsServiceProvider).getSavedMixes();

  /// Keeps a new mix.
  void add(Map<NightSound, double> volumes, {required Duration timer}) {
    if (volumes.isEmpty) return;
    final number = state.fold(1, (next, mix) => math.max(next, mix.number + 1));
    _keep([...state, SavedMix(number: number, volumes: volumes, timer: timer)]);
  }

  /// Puts other sounds and timer in the mix [number].
  void replace(
    int number,
    Map<NightSound, double> volumes, {
    required Duration timer,
  }) {
    if (volumes.isEmpty) return;
    _change(number, (mix) => mix.copyWith(volumes: volumes, timer: timer));
  }

  void rename(int number, String name) =>
      _change(number, (mix) => mix.copyWith(name: name));

  void delete(int number) => _keep([
    for (final mix in state)
      if (mix.number != number) mix,
  ]);

  void _change(int number, SavedMix Function(SavedMix) change) => _keep([
    for (final mix in state) mix.number == number ? change(mix) : mix,
  ]);

  void _keep(List<SavedMix> mixes) {
    state = mixes;
    unawaited(ref.read(settingsServiceProvider).saveSavedMixes(mixes));
  }
}
