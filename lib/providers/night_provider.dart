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
import '../models/saved_mix.dart';
import 'night_state.dart';
import 'playback_provider.dart';

export '../models/night_sound.dart';
export '../models/saved_mix.dart';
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

  /// How long a sound takes to come in and to go away when touched.
  static const fadeIn = Duration(seconds: 2);
  static const fadeOut = Duration(milliseconds: 1200);
  static const _fadeStep = Duration(milliseconds: 50);

  final Map<NightSound, AudioPlayer> _players = {};
  final List<StreamSubscription<bool>> _subscriptions = [];
  final SleepTimer _timer = SleepTimer();

  /// Part of its volume each sound has reached while coming or going.
  final Map<NightSound, double> _levels = {};
  final Map<NightSound, Timer> _ramps = {};

  /// Counts the times the screen was opened.
  int _visit = 0;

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
    final mix = settings.getNightMix();

    return NightState(
      timer: settings.getNightTimer() ?? defaultTimer,
      mixes: settings.getSavedMixes(),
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
    await ref.read(playbackProvider.notifier).suspend();
  }

  /// Lets the sounds fade away and brings the radio back.
  Future<void> leave() async {
    final visit = _visit;
    final fading = state.isPaused ? <NightSound>{} : state.sounds;
    _remember();
    state = state.copyWith(sounds: const {}, isPaused: false, secondsLeft: 0);
    // The volume is left as it is, not to get louder just before going.
    _timer.cancel();

    if (fading.isNotEmpty) {
      for (final sound in fading) {
        _ramp(sound, 0, over: fadeOut);
      }
      await Future<void>.delayed(fadeOut);
      // The screen may have been opened again meanwhile.
      if (visit != _visit) return;
    }
    _disposePlayers();
    _fade = 1;
    ref.read(radioAudioHandlerProvider).giveBack();
    await ref.read(playbackProvider.notifier).resume();
  }

  /// Turns on the sounds that were last heard together.
  void playLastMix() {
    for (final sound in state.lastMix) {
      if (!state.sounds.contains(sound)) toggle(sound);
    }
  }

  void toggle(NightSound sound) {
    final isOn = state.sounds.contains(sound) && !state.isPaused;
    final sounds = {...state.sounds};
    isOn ? sounds.remove(sound) : sounds.add(sound);
    final wasPaused = state.isPaused;
    state = state.copyWith(sounds: sounds, isPaused: false);

    if (isOn) {
      _ramp(
        sound,
        0,
        over: fadeOut,
        then: () => unawaited(_players[sound]?.pause()),
      );
    } else {
      _remember();
      unawaited(_start(sound));
    }
    if (wasPaused) _playAll();
    _followTimer();
    _report();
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

  /// Keeps what is turned on as a new mix.
  void saveMix() {
    if (state.sounds.isEmpty) return;
    final number = state.mixes.fold(
      1,
      (next, mix) => math.max(next, mix.number + 1),
    );
    _keep([
      ...state.mixes,
      SavedMix(number: number, volumes: _heard(), timer: state.timer),
    ]);
  }

  /// Puts what is turned on in the place of the mix [number].
  void replaceMix(int number) {
    if (state.sounds.isEmpty) return;
    _change(
      number,
      (mix) => mix.copyWith(volumes: _heard(), timer: state.timer),
    );
  }

  void renameMix(int number, String name) =>
      _change(number, (mix) => mix.copyWith(name: name));

  void deleteMix(int number) => _keep([
    for (final mix in state.mixes)
      if (mix.number != number) mix,
  ]);

  Map<NightSound, double> _heard() => {
    for (final sound in state.sounds) sound: state.volumeOf(sound),
  };

  void _change(int number, SavedMix Function(SavedMix) change) => _keep([
    for (final mix in state.mixes) mix.number == number ? change(mix) : mix,
  ]);

  void _keep(List<SavedMix> mixes) {
    state = state.copyWith(mixes: mixes);
    unawaited(ref.read(settingsServiceProvider).saveSavedMixes(mixes));
  }

  /// Sets how loud [sound] is among the others.
  void setVolume(NightSound sound, double volume) {
    state = state.copyWith(volumes: {...state.volumes, sound: volume});
    unawaited(_players[sound]?.setVolume(_playerVolume(sound)));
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
    var player = _players[sound];
    try {
      if (player == null) {
        player = _players[sound] = AudioPlayer();
        await player.setLoopMode(LoopMode.one);
        await player.setAudioSource(ref.read(nightSoundSourceProvider)(sound));
        _follow(sound, player);
      }
      await player.setVolume(_playerVolume(sound));
      // The screen may have gone, or the sound be off, after loading.
      if (!_isCurrent(sound, player)) return;
      if (!state.sounds.contains(sound) || state.isPaused) return;
      // Completes when playback stops, so it is not awaited.
      unawaited(player.play());
      _ramp(sound, 1, over: fadeIn);
    } catch (e) {
      debugPrint('Error playing $sound: $e');
      if (player == null || !_isCurrent(sound, player)) return;
      state = state.copyWith(sounds: {...state.sounds}..remove(sound));
      unawaited(_players.remove(sound)?.dispose());
      _followTimer();
      _report();
    }
  }

  /// Whether [player] is still the one of [sound].
  bool _isCurrent(NightSound sound, AudioPlayer player) =>
      ref.mounted && _players[sound] == player;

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
    final duration = state.timer;
    if (state.sounds.isEmpty || duration == Duration.zero) {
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

  double _playerVolume(NightSound sound) =>
      state.volumeOf(sound) * sound.gain * _fade * (_levels[sound] ?? 0);

  /// Takes the level of [sound] to [target] little by little, and then calls
  /// [then].
  void _ramp(
    NightSound sound,
    double target, {
    required Duration over,
    void Function()? then,
  }) {
    _ramps.remove(sound)?.cancel();
    final from = _levels[sound] ?? 0;
    final steps = over.inMilliseconds ~/ _fadeStep.inMilliseconds;
    var step = 0;
    _ramps[sound] = Timer.periodic(_fadeStep, (timer) {
      _levels[sound] = from + (target - from) * ++step / steps;
      unawaited(_players[sound]?.setVolume(_playerVolume(sound)));
      if (step < steps) return;
      timer.cancel();
      _ramps.remove(sound);
      then?.call();
    });
  }

  void _cancelRamps() {
    for (final ramp in _ramps.values) {
      ramp.cancel();
    }
    _ramps.clear();
    _levels.clear();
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

  void _setFade(double fade) {
    if (fade == _fade) return;
    _fade = fade;
    for (final MapEntry(key: sound, value: player) in _players.entries) {
      unawaited(player.setVolume(_playerVolume(sound)));
    }
  }

  /// Turns every sound off.
  void _silence() {
    _remember();
    _cancelRamps();
    state = state.copyWith(sounds: const {}, isPaused: false);
    for (final player in _players.values) {
      unawaited(player.pause());
    }
    _cancelTimer();
  }

  void _disposePlayers() {
    _cancelRamps();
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
