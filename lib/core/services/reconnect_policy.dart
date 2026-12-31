/// How playback reconnects when a live stream fails.
class ReconnectPolicy {
  /// Consecutive attempts made before giving up.
  final int maxAttempts;

  /// Wait before each attempt.
  final Duration delay;

  /// Time the stream has to play for the attempts to be counted anew.
  final Duration stablePeriod;

  const ReconnectPolicy({
    this.maxAttempts = 3,
    this.delay = const Duration(seconds: 2),
    this.stablePeriod = const Duration(seconds: 30),
  });
}
