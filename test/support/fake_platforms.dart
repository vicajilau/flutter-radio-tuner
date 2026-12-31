import 'dart:async';

import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/services/reconnect_policy.dart';
import 'package:las_fuesas/models/station_model.dart';
import 'package:las_fuesas/providers/playback_provider.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'fake_repository.dart';
import 'fake_system_volume.dart';

class FakeConnectivity extends ConnectivityPlatform
    with MockPlatformInterfaceMixin {
  final changes = StreamController<List<ConnectivityResult>>.broadcast();
  List<ConnectivityResult> current = [ConnectivityResult.wifi];

  void emit(ConnectivityResult result) {
    current = [result];
    changes.add(current);
  }

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => current;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => changes.stream;
}

class FakeAudioPlayer extends AudioPlayerPlatform {
  FakeAudioPlayer(super.id, this._platform);

  final FakeJustAudio _platform;

  final events = StreamController<PlaybackEventMessage>.broadcast();
  final data = StreamController<PlayerDataMessage>.broadcast();
  int loads = 0;
  double volume = 1;

  /// Simulates the stream failing while it plays.
  void failStream() => events.add(
    _event(ProcessingStateMessage.idle, errorCode: 1, errorMessage: 'Lost'),
  );

  /// Simulates the server closing the stream.
  void endStream() => events.add(_event(ProcessingStateMessage.completed));

  PlaybackEventMessage _event(
    ProcessingStateMessage processingState, {
    int? errorCode,
    String? errorMessage,
  }) => PlaybackEventMessage(
    processingState: processingState,
    updateTime: DateTime.now(),
    updatePosition: Duration.zero,
    bufferedPosition: Duration.zero,
    duration: null,
    icyMetadata: null,
    currentIndex: 0,
    androidAudioSessionId: null,
    errorCode: errorCode,
    errorMessage: errorMessage,
  );

  /// Simulates a change made outside the app, such as the notification button.
  void setPlayingExternally(bool playing) =>
      data.add(PlayerDataMessage(playing: playing));

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream => events.stream;

  @override
  Stream<PlayerDataMessage> get playerDataMessageStream => data.stream;

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    loads++;
    if (_platform.failingLoads > 0) {
      _platform.failingLoads--;
      throw PlatformException(code: '1', message: 'Unreachable');
    }
    events.add(_event(ProcessingStateMessage.ready));
    return LoadResponse(duration: null);
  }

  @override
  Future<PlayResponse> play(PlayRequest request) async => PlayResponse();
  @override
  Future<PauseResponse> pause(PauseRequest request) async => PauseResponse();
  @override
  Future<SetVolumeResponse> setVolume(SetVolumeRequest request) async {
    volume = request.volume;
    return SetVolumeResponse();
  }

  @override
  Future<SetSpeedResponse> setSpeed(SetSpeedRequest request) async =>
      SetSpeedResponse();
  @override
  Future<SetPitchResponse> setPitch(SetPitchRequest request) async =>
      SetPitchResponse();
  @override
  Future<SetSkipSilenceResponse> setSkipSilence(
    SetSkipSilenceRequest request,
  ) async => SetSkipSilenceResponse();
  @override
  Future<SetLoopModeResponse> setLoopMode(SetLoopModeRequest request) async =>
      SetLoopModeResponse();
  @override
  Future<SetShuffleModeResponse> setShuffleMode(
    SetShuffleModeRequest request,
  ) async => SetShuffleModeResponse();
  @override
  Future<SetShuffleOrderResponse> setShuffleOrder(
    SetShuffleOrderRequest request,
  ) async => SetShuffleOrderResponse();
  @override
  Future<SetAndroidAudioAttributesResponse> setAndroidAudioAttributes(
    SetAndroidAudioAttributesRequest request,
  ) async => SetAndroidAudioAttributesResponse();
  @override
  Future<SetAutomaticallyWaitsToMinimizeStallingResponse>
  setAutomaticallyWaitsToMinimizeStalling(
    SetAutomaticallyWaitsToMinimizeStallingRequest request,
  ) async => SetAutomaticallyWaitsToMinimizeStallingResponse();
}

class FakeJustAudio extends JustAudioPlatform with MockPlatformInterfaceMixin {
  final players = <FakeAudioPlayer>[];

  /// How many of the next loads fail.
  int failingLoads = 0;

  int get loads => players.fold(0, (total, p) => total + p.loads);

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async {
    final player = FakeAudioPlayer(request.id, this);
    players.add(player);
    return player;
  }

  @override
  Future<DisposePlayerResponse> disposePlayer(
    DisposePlayerRequest request,
  ) async => DisposePlayerResponse();

  @override
  Future<DisposeAllPlayersResponse> disposeAllPlayers(
    DisposeAllPlayersRequest request,
  ) async => DisposeAllPlayersResponse();
}

final testStation = Station.fromJson({
  'stationuuid': 'abc',
  'name': 'Test Radio',
  'url': 'https://stream.test/live',
});

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

/// Replaces the audio and connectivity platforms and starts playing
/// [testStation].
Future<
  ({
    ProviderContainer container,
    FakeJustAudio audio,
    FakeConnectivity connectivity,
  })
>
startPlayback({
  ReconnectPolicy policy = const ReconnectPolicy(),
  List<Override> overrides = const [],
}) async {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  for (final name in [
    'com.ryanheise.audio_session',
    'com.ryanheise.av_audio_session',
    'com.ryanheise.android_audio_manager',
  ]) {
    messenger.setMockMethodCallHandler(
      MethodChannel(name),
      (call) async => null,
    );
  }

  final connectivity = FakeConnectivity();
  ConnectivityPlatform.instance = connectivity;
  final audio = FakeJustAudio();
  JustAudioPlatform.instance = audio;

  final container = ProviderContainer(
    overrides: [
      stationRepositoryProvider.overrideWithValue(FakeRepository()),
      reconnectPolicyProvider.overrideWithValue(policy),
      systemVolumeProvider.overrideWithValue(FakeSystemVolume()),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);

  container.read(playbackProvider);
  await settle();
  await container.read(playbackProvider.notifier).playStation(testStation);
  await settle();

  return (container: container, audio: audio, connectivity: connectivity);
}
