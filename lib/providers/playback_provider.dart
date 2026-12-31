import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_volume_controller/flutter_volume_controller.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:audio_session/audio_session.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/di/di_providers.dart';
import '../core/services/reconnect_policy.dart';
import '../models/station_model.dart';
import 'history_revision_provider.dart';
import 'playback_state.dart';
import '../core/repositories/station_repository.dart';

export 'playback_state.dart';

part 'playback_provider.g.dart';

/// ============================================================================
/// PLAYBACK PROVIDER
/// ============================================================================
///
/// This provider is responsible exclusively for the audio playback lifecycle
/// and multimedia state management (Single Responsibility Principle).
///
/// **Key Responsibilities:**
/// 1. Orchestrates the physical [AudioPlayer] instance (`just_audio`) to stream radio URLs.
/// 2. Listens to live stream metadata (ICY metadata) and exposes the song/track title.
/// 3. Synchronizes system and application volume using `flutter_volume_controller`.
/// 4. Manages progressive sleep timers (fading out volume before pausing).
/// 5. Automatically pauses audio on internet loss and resumes playing upon recovery.
///
/// **Decoupling Rationale:**
/// Separating audio playback from the station browser / filters ensures that UI
/// text searches or country filter changes on the Home Screen do not trigger
/// rebuilds in the active player screen or disrupt the current audio session.
/// ============================================================================

/// Notifier managing system volume controls, sleep timer schedules, and audio playback streams.
@Riverpod(keepAlive: true)
class Playback extends _$Playback {
  final AudioPlayer _player = AudioPlayer();
  late final StationRepository _repository;

  Timer? _sleepTimer;
  Timer? _countdownTimer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  final List<StreamSubscription<Object?>> _playerSubscriptions = [];

  /// Track whether the user wants the radio to play.
  /// Used to distinguish between a network pause and a user pause/stop.
  bool _userWantsToPlay = false;

  /// True while a pause requested by the connectivity listener is pending, so
  /// that it is not mistaken for a pause made by the user.
  bool _pausingForNetwork = false;

  /// Counter to track the active async play task, canceling any older retry loops.
  int _activePlayCount = 0;

  late final ReconnectPolicy _reconnectPolicy;

  /// Reconnections attempted since the stream last played steadily.
  int _reconnects = 0;

  /// Play session that is currently loading a station, if any. Its failures are
  /// handled by the loading retry loop.
  int? _loadingSession;

  /// Play session that is waiting to reconnect, if any.
  int? _recoveringSession;

  /// Runs while the stream plays without interruption, and resets [_reconnects]
  /// when it completes.
  Timer? _stableTimer;

  /// Notifies when the user returns to the app.
  AppLifecycleListener? _lifecycleListener;

  /// Exposed getter to access the raw [AudioPlayer] if direct controller hooks are needed.
  AudioPlayer get player => _player;

  @override
  PlaybackState build() {
    // Resolve repository dependency via Riverpod DI
    _repository = ref.watch(stationRepositoryProvider);
    _reconnectPolicy = ref.watch(reconnectPolicyProvider);

    // Dispose listeners, streams, and player hardware resources when provider is destroyed
    ref.onDispose(() {
      _connectivitySubscription?.cancel();
      for (final subscription in _playerSubscriptions) {
        subscription.cancel();
      }
      _sleepTimer?.cancel();
      _countdownTimer?.cancel();
      _stableTimer?.cancel();
      _lifecycleListener?.dispose();
      _player.dispose();
    });

    // Defer synchronous stream listening and listeners setup to run immediately
    // after the initial PlaybackState is successfully registered in the ProviderScope.
    Future.microtask(() {
      _initPlayerListeners();
      _initConnectivityListener();
      _initVolumeController();
      // The system can cut the network to the app without reporting the change
      // when it is restored, so it is checked again on return.
      _lifecycleListener = AppLifecycleListener(onResume: _retryIfOffline);
    });

    return PlaybackState();
  }

  /// Bind listeners to the physical player streams (playback status and ICY metadata).
  void _initPlayerListeners() {
    // The player can be paused or resumed from outside the app (notification,
    // lock screen, incoming call, unplugged headphones), so the user intent has
    // to follow it. The current value is skipped as it is not a change.
    final playingSubscription = _player.playingStream.skip(1).listen((playing) {
      if (!playing && _pausingForNetwork) {
        _pausingForNetwork = false;
        return;
      }
      _userWantsToPlay = playing;
    });

    final stateSubscription = _player.playerStateStream.listen((playerState) {
      final processingState = playerState.processingState;
      final isCompleted = processingState == ProcessingState.completed;

      state = state.copyWith(
        isPlaying: playerState.playing && !isCompleted,
        isBuffering:
            processingState == ProcessingState.buffering ||
            processingState == ProcessingState.loading,
        error: isCompleted ? () => null : null,
      );

      _trackStability(
        playerState.playing && processingState == ProcessingState.ready,
      );

      // A live stream never ends on its own, so the connection was dropped.
      if (isCompleted) {
        _recoverStream();
      }
    });

    // Failures while the station is playing, such as the server going away.
    final errorSubscription = _player.errorStream.listen((error) {
      debugPrint('Player error: ${error.message}');
      _recoverStream();
    });

    // Listen to ICY Metadata changes to extract current song and artist titles dynamically
    final metadataSubscription = _player.icyMetadataStream.listen(
      (icyMetadata) {
        final title = icyMetadata?.info?.title;
        debugPrint('Received ICY Metadata: $title');
        state = state.copyWith(currentTrackTitle: () => title);
      },
      onError: (Object e) {
        debugPrint('ICY Metadata stream error: $e');
      },
    );

    _playerSubscriptions.addAll([
      playingSubscription,
      stateSubscription,
      errorSubscription,
      metadataSubscription,
    ]);

    _player.setVolume(state.volume);
  }

  /// Reloads the station if it was left waiting for a connection.
  void _retryIfOffline() {
    if (_userWantsToPlay && state.error == PlaybackError.noInternet) {
      playStation(state.currentStation!, forceReload: true);
    }
  }

  /// Forgets past reconnections once the stream has played steadily for a while.
  void _trackStability(bool isSteady) {
    if (!isSteady) {
      _stableTimer?.cancel();
      _stableTimer = null;
      return;
    }
    _stableTimer ??= Timer(
      _reconnectPolicy.stablePeriod,
      () => _reconnects = 0,
    );
  }

  /// Reloads the current station after its stream fails, giving up and showing
  /// an error after too many consecutive attempts.
  Future<void> _recoverStream() async {
    final station = state.currentStation;
    final session = _activePlayCount;
    if (station == null ||
        !_userWantsToPlay ||
        _loadingSession == session ||
        _recoveringSession == session) {
      return;
    }

    if (_reconnects >= _reconnectPolicy.maxAttempts) {
      _userWantsToPlay = false;
      state = state.copyWith(
        error: () => PlaybackError.streamOffline,
        isBuffering: false,
        isPlaying: false,
      );
      await _player.stop();
      return;
    }

    _reconnects++;
    _recoveringSession = session;
    state = state.copyWith(isBuffering: true);
    await Future.delayed(_reconnectPolicy.delay);
    if (!ref.mounted) return;
    _recoveringSession = null;

    // The user may have paused or changed station in the meantime.
    if (_userWantsToPlay && session == _activePlayCount) {
      await _loadStation(station, forceReload: true);
    }
  }

  /// Bind listener to network connectivity changes.
  /// Performs auto-pausing on disconnect and automatic re-buffering once connection returns.
  void _initConnectivityListener() {
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      (List<ConnectivityResult> results) async {
        final hasConnection = !results.contains(ConnectivityResult.none);

        if (!hasConnection) {
          // If internet connection is lost, pause if we were trying to play
          if (_userWantsToPlay) {
            debugPrint('Internet connection lost. Pausing playback.');
            // Pausing a paused player emits nothing to consume the flag.
            _pausingForNetwork = _player.playing;
            await _player.pause();
            state = state.copyWith(
              isPlaying: false,
              error: () => PlaybackError.noInternet,
            );
          }
        } else {
          // If connection returns/changes and the user wants to play, re-trigger stream buffering
          if (_userWantsToPlay && state.currentStation != null) {
            final isPlayerStuck =
                _player.processingState == ProcessingState.buffering ||
                _player.processingState == ProcessingState.loading;
            if (!state.isPlaying || isPlayerStuck || state.error != null) {
              debugPrint(
                'Internet connection restored/changed. Re-buffering stream.',
              );
              state = state.copyWith(isBuffering: true, error: () => null);
              try {
                await playStation(state.currentStation!, forceReload: true);
              } catch (e) {
                debugPrint('Auto-reconnection failed: $e');
              }
            }
          }
        }
      },
      onError: (Object e) {
        debugPrint('Connectivity stream error: $e');
      },
    );
  }

  /// The system volume is left alone in tests, where there is none.
  bool get _isTest =>
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  /// Initialize system volume and sync it with our player instance.
  Future<void> _initVolumeController() async {
    if (_isTest) {
      state = state.copyWith(volume: 1.0);
      return;
    }

    try {
      // Hide the OS volume bar overlay since we display a custom volume slider in UI
      await FlutterVolumeController.updateShowSystemUI(false);

      final double? systemVolume = await FlutterVolumeController.getVolume();
      if (systemVolume != null) {
        state = state.copyWith(volume: systemVolume);
        _player.setVolume(systemVolume);
      }

      // Keep app volume and system volume perfectly synced
      FlutterVolumeController.addListener((vol) {
        state = state.copyWith(volume: vol);
        _player.setVolume(vol);
      });
    } catch (e) {
      debugPrint('Failed to initialize volume controller: $e');
    }
  }

  /// Play a selected radio station.
  ///
  /// Loads the audio stream URL, configures lock screen metadata/background tasks,
  /// saves the station into the local history database, and starts playing.
  /// Retries connection up to 3 times with delays if the initial load fails.
  Future<void> playStation(Station station, {bool forceReload = false}) {
    _reconnects = 0;
    return _loadStation(station, forceReload: forceReload);
  }

  Future<void> _loadStation(Station station, {bool forceReload = false}) async {
    // Check initial connectivity before trying to connect
    final connectivityResults = await Connectivity().checkConnectivity();
    final hasConnection = !connectivityResults.contains(
      ConnectivityResult.none,
    );
    if (!hasConnection) {
      state = state.copyWith(
        currentStation: () => station,
        error: () => PlaybackError.noInternet,
        isBuffering: false,
        isPlaying: false,
      );
      _userWantsToPlay =
          true; // Mark as true so it auto-plays when internet returns!
      return;
    }

    if (!forceReload &&
        state.currentStation?.stationuuid == station.stationuuid &&
        _player.processingState == ProcessingState.ready) {
      togglePlay();
      return;
    }

    _userWantsToPlay = true;
    _activePlayCount++;
    final int myPlaySession = _activePlayCount;
    _loadingSession = myPlaySession;

    await _player.setVolume(state.volume);

    state = state.copyWith(
      currentStation: () => station,
      isBuffering: true,
      error: () => null,
      currentTrackTitle: () => null,
    );

    // Not awaited, so that saving does not delay playback.
    _saveToHistory(station);

    int retries = 0;
    while (retries < 3) {
      if (!_userWantsToPlay || myPlaySession != _activePlayCount) {
        return;
      }

      try {
        final session = await AudioSession.instance;
        await session.configure(const AudioSessionConfiguration.music());
        await session.setActive(true);

        await _player.setVolume(state.volume);

        final String streamUrl = station.urlResolved.isNotEmpty
            ? station.urlResolved
            : station.url;

        debugPrint(
          'Loading live radio stream (Attempt ${retries + 1}): $streamUrl',
        );

        if (myPlaySession != _activePlayCount) {
          return;
        }

        // Set audio source with metadata matching background capabilities
        await _player.setAudioSource(
          AudioSource.uri(
            Uri.parse(streamUrl),
            tag: MediaItem(
              id: station.stationuuid,
              album: station.country.isNotEmpty
                  ? station.country
                  : 'Las Fuesas',
              title: station.name,
              artUri: station.favicon.isNotEmpty
                  ? Uri.tryParse(station.favicon)
                  : null,
            ),
          ),
        );

        if (!_userWantsToPlay || myPlaySession != _activePlayCount) {
          return;
        }
        _loadingSession = null;
        _player.play();
        return; // Success!
      } catch (e) {
        debugPrint('Error playing stream (Attempt ${retries + 1}): $e');
        retries++;

        if (myPlaySession != _activePlayCount) {
          return;
        }

        if (retries >= 3 || !_userWantsToPlay) {
          state = state.copyWith(
            error: () => PlaybackError.streamOffline,
            isBuffering: false,
            isPlaying: false,
          );
          _userWantsToPlay = false; // Reset if all retries fail
          await _player.stop();
          return;
        }
        state = state.copyWith(isBuffering: true, error: () => null);
        debugPrint('Retrying stream in 2 seconds...');
        await Future.delayed(const Duration(seconds: 2));
      }
    }
  }

  /// Stores [station] as recently played and reports the change.
  Future<void> _saveToHistory(Station station) async {
    await _repository.addHistory(station);
    if (ref.mounted) ref.read(historyRevisionProvider.notifier).bump();
  }

  /// Toggle play and pause state for the active station.
  void togglePlay() {
    if (state.currentStation == null) {
      return;
    }

    if (state.error != null) {
      // Loading again also checks whether the connection is back.
      playStation(state.currentStation!, forceReload: true);
    } else if (state.isPlaying) {
      _userWantsToPlay = false;
      _activePlayCount++; // Invalidate any running retry loops
      _player.pause();
    } else {
      _userWantsToPlay = true;
      _player.play();
    }
  }

  /// Stop playback, cancel active sleep timers, and clear active station fields.
  Future<void> stopRadio() async {
    _userWantsToPlay = false;
    _activePlayCount++; // Invalidate any running retry loops
    cancelSleepTimer();
    state = state.copyWith(
      isBuffering: false,
      isPlaying: false,
      currentStation: () => null,
      currentTrackTitle: () => null,
      error: () => null,
    );
    await _player.stop();
  }

  /// Set the system and player volume level.
  void setVolume(double val) {
    final volume = val.clamp(0.0, 1.0);
    state = state.copyWith(volume: volume);

    if (!_isTest) {
      try {
        FlutterVolumeController.setVolume(volume);
      } catch (e) {
        debugPrint('Failed to set system volume: $e');
      }
    }

    _player.setVolume(volume);
  }

  /// Mute or restore volume levels.
  void toggleMute() {
    if (state.isMuted) {
      setVolume(state.previousVolume > 0.0 ? state.previousVolume : 0.8);
    } else {
      state = state.copyWith(previousVolume: state.volume);
      setVolume(0.0);
    }
  }

  /// Start a sleep timer to pause playback after a duration.
  ///
  /// Spawns a periodic timer to update the countdown in UI and schedules
  /// a fading process that smoothly lowers the volume before pausing the player.
  void startSleepTimer(Duration duration) {
    cancelSleepTimer();

    state = state.copyWith(sleepTimeLeftSeconds: duration.inSeconds);

    // Periodic timer to tick down seconds in UI
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.sleepTimeLeftSeconds > 0) {
        state = state.copyWith(
          sleepTimeLeftSeconds: state.sleepTimeLeftSeconds - 1,
        );
      } else {
        timer.cancel();
      }
    });

    // Sleep trigger timer
    _sleepTimer = Timer(duration, () async {
      debugPrint('Sleep timer triggered. Stopping playback.');
      _userWantsToPlay = false;
      _activePlayCount++; // Invalidate any running retry loops

      // Fade-out volume control
      const int steps = 10;
      final double initialPlayerVolume = _player.volume;
      final double stepVolume = initialPlayerVolume / steps;

      for (int i = 1; i <= steps; i++) {
        await Future.delayed(const Duration(milliseconds: 150));
        await _player.setVolume(
          (initialPlayerVolume - (stepVolume * i)).clamp(0.0, 1.0),
        );
      }

      _player.pause();

      // Restore initial volume level for when player starts next time
      await _player.setVolume(initialPlayerVolume);
      cancelSleepTimer();
    });
  }

  /// Cancel any active sleep timers and reset countdown seconds.
  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _countdownTimer?.cancel();
    _countdownTimer = null;
    state = state.copyWith(sleepTimeLeftSeconds: 0);
  }
}
