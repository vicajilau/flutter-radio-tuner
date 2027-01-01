import 'dart:async';
import 'dart:math' as math;

import 'package:audio_service/audio_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/di/di_providers.dart';
import '../core/services/audio_coordinator.dart';
import '../core/services/night_player.dart';
import '../core/services/sleep_timer.dart';
import '../models/night_sound.dart';
import '../models/saved_mix.dart';
import 'night_state.dart';

export '../models/night_sound.dart';
export '../models/saved_mix.dart';
export 'night_state.dart';

part 'night_provider.g.dart';

/// What is heard on the night screen: which sounds, how loud, and until when.
///
/// The radio is silent from [enter] to [leave].
@Riverpod(keepAlive: true)
class Night extends _$Night implements SystemControls {
  static const defaultTimer = Duration(minutes: 30);

  /// The last part of the countdown, in which the volume goes down.
  static const fadeSeconds = 60;

  late final NightPlayer _player;
  final SleepTimer _timer = SleepTimer();

  /// Counts the times the screen was opened.
  int _visit = 0;

  /// Name of the whole in the notification.
  String _title = '';

  @override
  NightState build() {
    _player = NightPlayer(
      source: ref.watch(nightSoundSourceProvider),
      onExternalChange: ({required isPlaying}) =>
          isPlaying ? onSystemPlay() : onSystemPause(),
      onFailed: _forget,
    );
    ref.onDispose(() {
      _timer.cancel();
      _player.release();
    });

    final settings = ref.watch(settingsServiceProvider);
    final mix = settings.getNightMix();
    return NightState(
      timer: settings.getNightTimer() ?? defaultTimer,
      lastMix: {
        for (final sound in NightSound.values)
          if (mix.contains(sound.name)) sound,
      },
      volumes: {
        for (final sound in NightSound.values)
          sound: ?settings.getSoundVolume(sound.name),
      },
    );
  }

  Future<void> enter({required String title}) async {
    _visit++;
    _title = title;
    // Its volume is only changed with the buttons of the device, so the bar of
    // the system has to show.
    unawaited(ref.read(systemVolumeProvider).showBar(true));
    await ref.read(audioCoordinatorProvider).borrow(this);
  }

  /// Lets the sounds fade away and brings the radio back.
  Future<void> leave() async {
    final visit = _visit;
    unawaited(ref.read(systemVolumeProvider).showBar(false));
    _remember();
    state = state.copyWith(sounds: const {}, isPaused: false, secondsLeft: 0);
    // The volume is left as it is, not to get louder just before going.
    _timer.cancel();

    await _player.fadeAway();
    // The screen may have been opened again meanwhile.
    if (visit != _visit) return;
    _player.release();
    await ref.read(audioCoordinatorProvider).giveBack();
  }

  void toggle(NightSound sound) {
    final isOn = state.sounds.contains(sound) && !state.isPaused;
    final sounds = {...state.sounds};
    isOn ? sounds.remove(sound) : sounds.add(sound);
    final wasPaused = state.isPaused;
    state = state.copyWith(sounds: sounds, isPaused: false);

    if (wasPaused) _player.resume();
    if (isOn) {
      _player.turnOff(sound);
    } else {
      _remember();
      unawaited(_player.turnOn(sound, volume: state.volumeOf(sound)));
    }
    _followTimer();
    _report();
  }

  /// Turns on the sounds that were last heard together.
  void playLastMix() {
    for (final sound in state.lastMix) {
      if (!state.sounds.contains(sound)) toggle(sound);
    }
  }

  /// Turns on the sounds of [mix] at their volumes, and the rest off, with its
  /// timer counting from now.
  void playMix(SavedMix mix) {
    if (state.isPaused) onSystemPlay();
    for (final MapEntry(key: sound, value: volume) in mix.volumes.entries) {
      setVolume(sound, volume);
      unawaited(saveVolume(sound));
    }
    // First on and then off, so that there is always something playing and
    // the countdown goes on.
    final others = state.sounds.difference(mix.volumes.keys.toSet());
    for (final sound in mix.volumes.keys) {
      if (!state.sounds.contains(sound)) toggle(sound);
    }
    others.forEach(toggle);
    setTimer(mix.timer);
    _remember();
  }

  /// Sets how loud [sound] is among the others.
  void setVolume(NightSound sound, double volume) {
    state = state.copyWith(volumes: {...state.volumes, sound: volume});
    _player.setVolume(sound, volume);
  }

  /// Remembers the volume of [sound] for next time.
  Future<void> saveVolume(NightSound sound) => ref
      .read(settingsServiceProvider)
      .saveSoundVolume(sound.name, state.volumeOf(sound));

  /// Chooses when everything stops, counting from now. Null to never stop.
  void setTimer(Duration? duration) {
    final timer = duration ?? Duration.zero;
    state = state.copyWith(timer: timer);
    unawaited(ref.read(settingsServiceProvider).saveNightTimer(timer));
    _cancelTimer();
    _followTimer();
    _report();
  }

  @override
  void onSystemPlay() {
    state = state.copyWith(isPaused: false);
    _player.resume();
    _report();
  }

  @override
  void onSystemPause() {
    state = state.copyWith(isPaused: true);
    _player.pause();
    _report();
  }

  @override
  void onSystemStop() {
    ref.read(audioCoordinatorProvider).keepRadioQuiet();
    _silence();
    _report();
  }

  void _forget(NightSound sound) {
    state = state.copyWith(sounds: {...state.sounds}..remove(sound));
    _followTimer();
    _report();
  }

  /// Keeps what is turned on, if anything, to bring it back another time.
  void _remember() {
    final sounds = state.sounds;
    if (sounds.isEmpty) return;
    state = state.copyWith(lastMix: sounds);
    unawaited(
      ref.read(settingsServiceProvider).saveNightMix({
        for (final sound in sounds) sound.name,
      }),
    );
  }

  /// The countdown runs while there is something to stop.
  void _followTimer() {
    final duration = state.timer;
    if (state.sounds.isEmpty || duration == Duration.zero) {
      _cancelTimer();
    } else if (state.secondsLeft == 0) {
      _timer.start(
        duration,
        onTick: (seconds) {
          state = state.copyWith(secondsLeft: seconds);
          _player.fade = math.min(1, seconds / fadeSeconds);
          // The countdown goes on while paused, and the system only moves its
          // progress bar forward by itself while playing.
          if (state.isPaused) _report();
        },
        onExpired: () {
          ref.read(audioCoordinatorProvider).keepRadioQuiet();
          _silence();
          _report();
        },
      );
    }
  }

  void _cancelTimer() {
    _timer.cancel();
    state = state.copyWith(secondsLeft: 0);
    _player.fade = 1;
  }

  /// Turns every sound off.
  void _silence() {
    _remember();
    state = state.copyWith(sounds: const {}, isPaused: false);
    _player.stop();
    _cancelTimer();
  }

  /// Tells the system what is heard, with the countdown as its progress.
  void _report() {
    final isCounting = state.secondsLeft > 0;
    ref
        .read(audioCoordinatorProvider)
        .report(
          MediaItem(
            id: 'night',
            title: _title,
            album: 'Las Fuesas',
            artUri: ref.read(nightArtworkProvider),
            duration: isCounting ? state.timer : null,
          ),
          isActive: state.sounds.isNotEmpty,
          isPlaying: state.isSounding,
          position: isCounting
              ? state.timer - Duration(seconds: state.secondsLeft)
              : Duration.zero,
        );
  }
}
