import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../../models/night_sound.dart';

/// Plays the sounds of the night, each with a player of its own so that they
/// can be combined, and brings them in and out little by little.
class NightPlayer {
  NightPlayer({
    required this.source,
    required this.onExternalChange,
    required this.onFailed,
  });

  /// How long a sound takes to come in and to go away.
  static const fadeIn = Duration(seconds: 2);
  static const fadeOut = Duration(milliseconds: 1200);
  static const _fadeStep = Duration(milliseconds: 50);

  /// Where each sound comes from.
  final AudioSource Function(NightSound) source;

  /// Something outside the app, such as a call or unplugged headphones, paused
  /// or resumed them.
  final void Function({required bool isPlaying}) onExternalChange;

  /// A sound could not be played.
  final void Function(NightSound) onFailed;

  final Map<NightSound, AudioPlayer> _players = {};
  final List<StreamSubscription<bool>> _subscriptions = [];
  final Map<NightSound, Timer> _ramps = {};

  /// Part of its volume each sound has reached while coming or going.
  final Map<NightSound, double> _levels = {};
  final Map<NightSound, double> _volumes = {};
  final Set<NightSound> _on = {};
  bool _isPaused = false;
  double _fade = 1;

  Future<void> turnOn(NightSound sound, {required double volume}) async {
    _on.add(sound);
    _volumes[sound] = volume;

    var player = _players[sound];
    try {
      if (player == null) {
        player = _players[sound] = AudioPlayer();
        await player.setLoopMode(LoopMode.one);
        await player.setAudioSource(source(sound));
        _follow(sound, player);
      }
      await player.setVolume(_playerVolume(sound));
      // It may have been released or turned off while loading.
      if (_players[sound] != player) return;
      if (!_on.contains(sound) || _isPaused) return;
      // Completes when playback stops, so it is not awaited.
      unawaited(player.play());
      _ramp(sound, 1, over: fadeIn);
    } catch (e) {
      debugPrint('Error playing $sound: $e');
      if (player == null || _players[sound] != player) return;
      _on.remove(sound);
      unawaited(_players.remove(sound)?.dispose());
      onFailed(sound);
    }
  }

  void turnOff(NightSound sound) {
    _on.remove(sound);
    _ramp(
      sound,
      0,
      over: fadeOut,
      then: () => unawaited(_players[sound]?.pause()),
    );
  }

  void pause() {
    _isPaused = true;
    for (final player in _players.values) {
      unawaited(player.pause());
    }
  }

  void resume() {
    _isPaused = false;
    for (final sound in _on) {
      unawaited(_players[sound]?.play());
    }
  }

  void setVolume(NightSound sound, double volume) {
    _volumes[sound] = volume;
    _apply(sound);
  }

  /// Lowers all of them at once, from 1 to 0, as a countdown ends.
  set fade(double value) {
    if (value == _fade) return;
    _fade = value;
    _players.keys.forEach(_apply);
  }

  /// Silences them at once.
  void stop() {
    _cancelRamps();
    _on.clear();
    _isPaused = false;
    for (final player in _players.values) {
      unawaited(player.pause());
    }
    fade = 1;
  }

  /// Lets what is sounding go away, and completes once it has.
  Future<void> fadeAway() async {
    final sounding = _isPaused ? <NightSound>{} : {..._on};
    _on.clear();
    if (sounding.isEmpty) return;
    for (final sound in sounding) {
      _ramp(sound, 0, over: fadeOut);
    }
    await Future<void>.delayed(fadeOut);
  }

  /// Frees the players. They are created again when needed.
  void release() {
    _cancelRamps();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    for (final player in _players.values) {
      unawaited(player.dispose());
    }
    _players.clear();
    _on.clear();
    _isPaused = false;
    _fade = 1;
  }

  /// A player paused or resumed on its own, and the rest have to follow.
  void _follow(NightSound sound, AudioPlayer player) {
    _subscriptions.add(
      player.playingStream.skip(1).listen((isPlaying) {
        if (!_on.contains(sound) || isPlaying != _isPaused) return;
        onExternalChange(isPlaying: isPlaying);
      }),
    );
  }

  double _playerVolume(NightSound sound) =>
      (_volumes[sound] ?? 1) * sound.gain * _fade * (_levels[sound] ?? 0);

  void _apply(NightSound sound) =>
      unawaited(_players[sound]?.setVolume(_playerVolume(sound)));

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
      _apply(sound);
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
}
