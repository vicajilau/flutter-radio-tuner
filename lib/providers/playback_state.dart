import '../models/station_model.dart';

/// Type-safe enum for representing playback errors and connection states.
enum PlaybackError {
  /// The internet connection is disconnected.
  noInternet,

  /// The audio stream URL failed to load (offline or invalid node).
  streamOffline,

  /// General playback engine or volume service exception.
  playbackError,
}

/// Immutable state representing the active audio player session.
class PlaybackState {
  /// The station currently loaded in the player. Null if no station is loaded.
  final Station? currentStation;

  /// True if the audio player is actively playing stream buffers.
  final bool isPlaying;

  /// True if the stream is loading, buffering, or resolving URLs.
  final bool isBuffering;

  /// The current volume level, bounded between 0.0 (muted) and 1.0 (maximum).
  final double volume;

  /// The last non-zero volume recorded before muting. Used to restore volume.
  final double previousVolume;

  /// Type-safe error type in case stream loading or network connection fails.
  final PlaybackError? error;

  /// Number of seconds left before the active sleep timer stops playback.
  final int sleepTimeLeftSeconds;

  /// The current song title and artist retrieved in real-time from the stream (ICY metadata).
  final String? currentTrackTitle;

  PlaybackState({
    this.currentStation,
    this.isPlaying = false,
    this.isBuffering = false,
    this.volume = 0.8,
    this.previousVolume = 0.8,
    this.error,
    this.sleepTimeLeftSeconds = 0,
    this.currentTrackTitle,
  });

  /// Check whether the player is currently muted (volume is exactly 0).
  bool get isMuted => volume == 0.0;

  /// Check whether the sleep timer countdown is currently running.
  bool get isSleepTimerActive => sleepTimeLeftSeconds > 0;

  /// Return the remaining sleep timer duration formatted as MM:SS (e.g. "14:59").
  String get sleepTimeFormatted {
    if (sleepTimeLeftSeconds <= 0) {
      return '';
    }
    final int minutes = sleepTimeLeftSeconds ~/ 60;
    final int seconds = sleepTimeLeftSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  /// Create a copy of the state with modified fields.
  /// Nullable values like [currentStation], [error], and [currentTrackTitle]
  /// use a generator function `Value? Function()?` to allow explicitly resetting them to null.
  PlaybackState copyWith({
    Station? Function()? currentStation,
    bool? isPlaying,
    bool? isBuffering,
    double? volume,
    double? previousVolume,
    PlaybackError? Function()? error,
    int? sleepTimeLeftSeconds,
    String? Function()? currentTrackTitle,
  }) {
    return PlaybackState(
      currentStation: currentStation != null
          ? currentStation()
          : this.currentStation,
      isPlaying: isPlaying ?? this.isPlaying,
      isBuffering: isBuffering ?? this.isBuffering,
      volume: volume ?? this.volume,
      previousVolume: previousVolume ?? this.previousVolume,
      error: error != null ? error() : this.error,
      sleepTimeLeftSeconds: sleepTimeLeftSeconds ?? this.sleepTimeLeftSeconds,
      currentTrackTitle: currentTrackTitle != null
          ? currentTrackTitle()
          : this.currentTrackTitle,
    );
  }
}
