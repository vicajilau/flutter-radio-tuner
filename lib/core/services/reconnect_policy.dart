/// How playback reconnects when a live stream fails.
class ReconnectPolicy {
  const ReconnectPolicy({
    this.maxAttempts = 5,
    this.delay = const Duration(seconds: 2),
    this.stablePeriod = const Duration(seconds: 30),
  });

  /// Consecutive attempts made after a failure before giving up.
  final int maxAttempts;

  /// Wait before each attempt.
  final Duration delay;

  /// Time the stream has to play for the attempts to be counted anew.
  final Duration stablePeriod;
}
