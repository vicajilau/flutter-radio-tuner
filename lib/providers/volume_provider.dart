import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/di/di_providers.dart';

part 'volume_provider.g.dart';

/// The volume of the device, as the slider of the player shows it.
class VolumeState {
  const VolumeState({this.level = 0.8, this.previous = 0.8});

  /// From 0.0 (muted) to 1.0 (maximum).
  final double level;

  /// The level before muting, to go back to it.
  final double previous;

  bool get isMuted => level == 0.0;
}

/// Follows the volume of the device, and changes it.
@Riverpod(keepAlive: true)
class Volume extends _$Volume {
  @override
  VolumeState build() {
    final device = ref.watch(systemVolumeProvider);
    ref.onDispose(device.stopFollowing);
    // Followed once the initial state is in place.
    Future.microtask(
      () => device.follow(
        (level) => state = VolumeState(level: level, previous: state.previous),
      ),
    );
    return const VolumeState();
  }

  void set(double value) {
    final level = value.clamp(0.0, 1.0);
    state = VolumeState(level: level, previous: state.previous);
    unawaited(ref.read(systemVolumeProvider).set(level));
  }

  /// Mutes, or goes back to the level before muting.
  void toggleMute() {
    if (state.isMuted) {
      set(state.previous > 0.0 ? state.previous : 0.8);
    } else {
      state = VolumeState(level: state.level, previous: state.level);
      set(0);
    }
  }
}
