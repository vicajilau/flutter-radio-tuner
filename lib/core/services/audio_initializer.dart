import 'package:material_ui/material_ui.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio_background/just_audio_background.dart';

/// Helper class to initialize and configure system-level audio properties.
/// Sets up the [AudioSession] configuration for media playback and integrates
/// the [JustAudioBackground] service for background notification controls.
class AudioInitializer {
  /// Initializes the background audio service configurations and audio session policies
  static Future<void> initialize() async {
    // Configure audio session for background playback and iOS silent switch exclusion
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (e) {
      debugPrint('AudioSession configuration failed: $e');
    }

    // Configure just_audio_background
    try {
      await JustAudioBackground.init(
        androidNotificationChannelId: 'com.vicajilau.lasfuesas.channel.audio',
        androidNotificationChannelName: 'Las Fuesas',
        androidNotificationIcon: 'drawable/ic_notification',
        // Android 12+ does not allow restarting a foreground service from the
        // background, so keep it while paused: playback resumes on its own
        // after a network drop. An ongoing notification requires stopping the
        // service on pause, so it cannot be enabled together with this.
        androidStopForegroundOnPause: false,
      );
    } catch (e) {
      debugPrint('JustAudioBackground init failed: $e');
    }
  }
}
