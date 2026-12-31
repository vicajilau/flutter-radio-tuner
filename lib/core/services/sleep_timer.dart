import 'dart:async';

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
