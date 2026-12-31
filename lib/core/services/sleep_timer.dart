import 'dart:async';

import 'package:just_audio/just_audio.dart';

/// Countdown, second by second, to the moment the radio should stop.
class SleepTimer {
  Timer? _timer;

  /// Calls [onTick] with the seconds left, starting now, and [onExpired] once
  /// there are none. A countdown already running is replaced.
  void start(
    Duration duration, {
    required void Function(int secondsLeft) onTick,
    required void Function() onExpired,
  }) {
    cancel();
    var secondsLeft = duration.inSeconds;
    onTick(secondsLeft);

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      onTick(--secondsLeft);
      if (secondsLeft <= 0) {
        cancel();
        onExpired();
      }
    });
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }
}

/// Lowers [player] little by little before pausing it, and leaves it ready to
/// play at the volume it had.
Future<void> fadeOutAndPause(AudioPlayer player) async {
  const steps = 10;
  final volume = player.volume;
  for (var step = 1; step <= steps; step++) {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    await player.setVolume((volume * (1 - step / steps)).clamp(0.0, 1.0));
  }

  unawaited(player.pause());
  await player.setVolume(volume);
}
