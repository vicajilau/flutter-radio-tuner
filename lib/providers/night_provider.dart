import 'dart:async';
import 'dart:math' as math;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/di/di_providers.dart';
import '../core/services/radio_audio_handler.dart';
import '../core/services/sleep_timer.dart';
import '../models/night_sound.dart';
import 'night_state.dart';
import 'playback_provider.dart';

export '../models/night_sound.dart';
export 'night_state.dart';

part 'night_provider.g.dart';

/// The sounds of the night screen: each one with a player of its own, so that
/// they can be combined, and one countdown to stop them all.
///
/// The radio is silent from [enter] to [leave].
@Riverpod(keepAlive: true)
class Night extends _$Night implements SystemControls {
  static const defaultTimer = Duration(minutes: 30);

  /// The last part of the countdown, in which the volume goes down.
  static const fadeSeconds = 60;

  final Map<NightSound, AudioPlayer> _players = {};
  final List<StreamSubscription<bool>> _subscriptions = [];
  final SleepTimer _timer = SleepTimer();

  /// Chosen time until everything stops. Null to never stop.
  Duration? _duration = defaultTimer;

  /// Part of its volume each sound has left, as the countdown ends.
  double _fade = 1;

  /// Name of the whole in the notification.
  String _title = '';

  @override
  NightState build() {
    ref.onDispose(() {
      _timer.cancel();
      _disposePlayers();
    });
    final settings = ref.watch(settingsServiceProvider);
    return NightState(
      volumes: {
        for (final sound in NightSound.values)
          sound: ?settings.getSoundVolume(sound.name),
      },
    );
  }

  Future<void> enter({required String title}) async {
    _title = title;
    await ref.read(playbackProvider.notifier).suspend();
  }

  Future<void> leave() async {
    _silence();
    _disposePlayers();
    ref.read(radioAudioHandlerProvider).giveBack();
    await ref.read(playbackProvider.notifier).resume();
  }

  void toggle(NightSound sound) {
    final isOn = state.sounds.contains(sound) && !state.isPaused;
    final sounds = {...state.sounds};
    isOn ? sounds.remove(sound) : sounds.add(sound);
    final wasPaused = state.isPaused;
    state = state.copyWith(sounds: sounds, isPaused: false);

    if (isOn) {
      unawaited(_players[sound]?.pause());
    } else {
      unawaited(_start(sound));
    }
    if (wasPaused) _playAll();
    _followTimer();
    _report();
  }

  /// Sets how loud [sound] is among the others.
  void setVolume(NightSound sound, double volume) {
    state = state.copyWith(volumes: {...state.volumes, sound: volume});
    unawaited(_players[sound]?.setVolume(volume * _fade));
  }

  /// Remembers the volume of [sound] for next time.
  Future<void> saveVolume(NightSound sound) => ref
      .read(settingsServiceProvider)
      .saveSoundVolume(sound.name, state.volumeOf(sound));

  /// Chooses when everything stops, counting from now. Null to never stop.
  void setTimer(Duration? duration) {
    _duration = duration;
    _cancelTimer();
    _followTimer();
  }

  @override
  void onSystemPlay() {
    state = state.copyWith(isPaused: false);
    _playAll();
    _report();
  }

  @override
  void onSystemPause() {
    state = state.copyWith(isPaused: true);
    for (final player in _players.values) {
      unawaited(player.pause());
    }
    _report();
  }

  @override
  void onSystemStop() {
    ref.read(playbackProvider.notifier).stayQuiet();
    _silence();
    _report();
  }

  Future<void> _start(NightSound sound) async {
    try {
      var player = _players[sound];
      if (player == null) {
        player = _players[sound] = AudioPlayer();
        await player.setLoopMode(LoopMode.one);
        await player.setAudioSource(ref.read(nightSoundSourceProvider)(sound));
        _follow(sound, player);
      }
      await player.setVolume(state.volumeOf(sound) * _fade);
      // It may have been turned off while loading.
      if (!state.sounds.contains(sound) || state.isPaused) return;
      // Completes when playback stops, so it is not awaited.
      unawaited(player.play());
    } catch (e) {
      debugPrint('Error playing $sound: $e');
      state = state.copyWith(sounds: {...state.sounds}..remove(sound));
      unawaited(_players.remove(sound)?.dispose());
      _followTimer();
      _report();
    }
  }

  /// Calls, unplugged headphones and the like pause or resume a player on its
  /// own, and the rest have to follow.
  void _follow(NightSound sound, AudioPlayer player) {
    _subscriptions.add(
      player.playingStream.skip(1).listen((playing) {
        if (!state.sounds.contains(sound) || playing != state.isPaused) return;
        playing ? onSystemPlay() : onSystemPause();
      }),
    );
  }

  void _playAll() {
    for (final sound in state.sounds) {
      unawaited(_players[sound]?.play());
    }
  }

  /// The countdown runs while there is something to stop.
  void _followTimer() {
    final duration = _duration;
    if (state.sounds.isEmpty || duration == null) {
      _cancelTimer();
    } else if (state.secondsLeft == 0) {
      _timer.start(
        duration,
        onTick: (seconds) {
          state = state.copyWith(secondsLeft: seconds);
          _setFade(math.min(1, seconds / fadeSeconds));
        },
        onExpired: () {
          ref.read(playbackProvider.notifier).stayQuiet();
          _silence();
          _report();
        },
      );
    }
  }

  void _cancelTimer() {
    _timer.cancel();
    state = state.copyWith(secondsLeft: 0);
    _setFade(1);
  }

  void _setFade(double fade) {
    if (fade == _fade) return;
    _fade = fade;
    for (final MapEntry(key: sound, value: player) in _players.entries) {
      unawaited(player.setVolume(state.volumeOf(sound) * fade));
    }
  }

  /// Turns every sound off.
  void _silence() {
    state = state.copyWith(sounds: const {}, isPaused: false);
    for (final player in _players.values) {
      unawaited(player.pause());
    }
    _cancelTimer();
  }

  void _disposePlayers() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    for (final player in _players.values) {
      unawaited(player.dispose());
    }
    _players.clear();
  }

  void _report() => ref
      .read(radioAudioHandlerProvider)
      .lend(
        this,
        MediaItem(id: 'night', title: _title, album: 'Las Fuesas'),
        isActive: state.sounds.isNotEmpty,
        isPlaying: state.isSounding,
      );
}
