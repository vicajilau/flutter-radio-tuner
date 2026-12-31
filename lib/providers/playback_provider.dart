import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:just_audio/just_audio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/di/di_providers.dart';
import '../core/repositories/station_repository.dart';
import '../core/services/reconnect_policy.dart';
import '../core/services/sleep_timer.dart';
import '../core/services/station_audio_source.dart';
import '../core/services/system_volume.dart';
import '../models/station_model.dart';
import 'history_revision_provider.dart';
import 'playback_state.dart';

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

  final SleepTimer _sleepTimer = SleepTimer();
  late final SystemVolume _systemVolume;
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

  @override
  PlaybackState build() {
    // Resolve repository dependency via Riverpod DI
    _repository = ref.watch(stationRepositoryProvider);
    _reconnectPolicy = ref.watch(reconnectPolicyProvider);
    _systemVolume = ref.watch(systemVolumeProvider);

    // Dispose listeners, streams, and player hardware resources when provider is destroyed
    ref.onDispose(() {
      _connectivitySubscription?.cancel();
      for (final subscription in _playerSubscriptions) {
        subscription.cancel();
      }
      _sleepTimer.cancel();
      _systemVolume.stopFollowing();
      _stableTimer?.cancel();
      _lifecycleListener?.dispose();
      _player.dispose();
    });

    // Defer synchronous stream listening and listeners setup to run immediately
    // after the initial PlaybackState is successfully registered in the ProviderScope.
    Future.microtask(() {
      _initPlayerListeners();
      _initConnectivityListener();
      unawaited(_followSystemVolume());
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
    _playerSubscriptions.add(
      _player.playingStream.skip(1).listen((playing) {
        if (!playing && _pausingForNetwork) {
          _pausingForNetwork = false;
          return;
        }
        _userWantsToPlay = playing;
      }),
    );

    _playerSubscriptions.add(
      _player.playerStateStream.listen((playerState) {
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
          unawaited(_recoverStream());
        }
      }),
    );

    // Failures while the station is playing, such as the server going away.
    _playerSubscriptions.add(
      _player.errorStream.listen((error) {
        debugPrint('Player error: ${error.message}');
        unawaited(_recoverStream());
      }),
    );

    // Listen to ICY Metadata changes to extract current song and artist titles dynamically
    _playerSubscriptions.add(
      _player.icyMetadataStream.listen(
        (icyMetadata) {
          final title = icyMetadata?.info?.title;
          debugPrint('Received ICY Metadata: $title');
          state = state.copyWith(currentTrackTitle: () => title);
        },
        onError: (Object e) {
          debugPrint('ICY Metadata stream error: $e');
        },
      ),
    );

    unawaited(_player.setVolume(state.volume));
  }

  /// Reloads the station if it was left waiting for a connection.
  void _retryIfOffline() {
    if (_userWantsToPlay && state.error == PlaybackError.noInternet) {
      unawaited(playStation(state.currentStation!, forceReload: true));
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
    await Future<void>.delayed(_reconnectPolicy.delay);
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

  Future<void> _followSystemVolume() => _systemVolume.follow((volume) {
    state = state.copyWith(volume: volume);
    unawaited(_player.setVolume(volume));
  });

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
    final myPlaySession = _activePlayCount;
    _loadingSession = myPlaySession;

    await _player.setVolume(state.volume);

    state = state.copyWith(
      currentStation: () => station,
      isBuffering: true,
      error: () => null,
      currentTrackTitle: () => null,
    );

    // Not awaited, so that saving does not delay playback.
    unawaited(_saveToHistory(station));

    var retries = 0;
    while (retries < 3) {
      if (!_userWantsToPlay || myPlaySession != _activePlayCount) {
        return;
      }

      try {
        final session = await AudioSession.instance;
        await session.configure(const AudioSessionConfiguration.music());
        await session.setActive(true);

        await _player.setVolume(state.volume);

        final source = stationAudioSource(station);

        debugPrint(
          'Loading live radio stream (Attempt ${retries + 1}): ${station.name}',
        );

        if (myPlaySession != _activePlayCount) {
          return;
        }

        await _player.setAudioSource(source);

        if (!_userWantsToPlay || myPlaySession != _activePlayCount) {
          return;
        }
        _loadingSession = null;
        // Completes when playback ends, so it is not awaited.
        unawaited(_player.play());
        return;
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
        await Future<void>.delayed(const Duration(seconds: 2));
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
      unawaited(playStation(state.currentStation!, forceReload: true));
    } else if (state.isPlaying) {
      _userWantsToPlay = false;
      _activePlayCount++; // Invalidate any running retry loops
      unawaited(_player.pause());
    } else {
      _userWantsToPlay = true;
      unawaited(_player.play());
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
    unawaited(_systemVolume.set(volume));
    unawaited(_player.setVolume(volume));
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

  /// Stops the radio after [duration], lowering the volume little by little.
  void startSleepTimer(Duration duration) {
    _sleepTimer.start(
      duration,
      onTick: (seconds) =>
          state = state.copyWith(sleepTimeLeftSeconds: seconds),
      onExpired: () => unawaited(_fallAsleep()),
    );
  }

  Future<void> _fallAsleep() async {
    debugPrint('Sleep timer triggered. Stopping playback.');
    _userWantsToPlay = false;
    _activePlayCount++; // Invalidate any running retry loops

    const steps = 10;
    final initialVolume = _player.volume;
    for (var step = 1; step <= steps; step++) {
      await Future<void>.delayed(const Duration(milliseconds: 150));
      await _player.setVolume(
        (initialVolume * (1 - step / steps)).clamp(0.0, 1.0),
      );
    }

    unawaited(_player.pause());
    // The next playback starts at the volume it had.
    await _player.setVolume(initialVolume);
  }

  /// Cancel any active sleep timers and reset countdown seconds.
  void cancelSleepTimer() {
    _sleepTimer.cancel();
    state = state.copyWith(sleepTimeLeftSeconds: 0);
  }
}
