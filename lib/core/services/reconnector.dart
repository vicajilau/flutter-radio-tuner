import 'dart:async';

import 'reconnect_policy.dart';

/// Counts the attempts to get a failing stream back, as [policy] says.
class Reconnector {
  Reconnector(this.policy);

  final ReconnectPolicy policy;

  /// Attempts made since the stream last played steadily.
  int _attempts = 0;

  /// Runs while the stream plays without interruption.
  Timer? _stableTimer;

  /// Forgets past attempts, for something the user asked to play.
  void reset() => _attempts = 0;

  /// Waits for the moment of the next attempt. False, right away, if there are
  /// none left.
  Future<bool> waitForNextAttempt() async {
    if (_attempts >= policy.maxAttempts) return false;
    _attempts++;
    await Future<void>.delayed(policy.delay);
    return true;
  }

  /// To be told whether the stream is playing without trouble. Once it has for
  /// long enough, the attempts are counted anew.
  void trackStability({required bool isSteady}) {
    if (!isSteady) {
      _stableTimer?.cancel();
      _stableTimer = null;
      return;
    }
    _stableTimer ??= Timer(policy.stablePeriod, reset);
  }

  void dispose() => _stableTimer?.cancel();
}
