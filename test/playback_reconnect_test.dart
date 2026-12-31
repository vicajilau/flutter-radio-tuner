import 'dart:async';

import 'package:connectivity_plus_platform_interface/connectivity_plus_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_radio_tuner/core/di/di_providers.dart';
import 'package:flutter_radio_tuner/core/repositories/station_repository.dart';
import 'package:flutter_radio_tuner/models/station_model.dart';
import 'package:flutter_radio_tuner/providers/playback_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _FakeConnectivity extends ConnectivityPlatform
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

class _FakeAudioPlayer extends AudioPlayerPlatform {
  _FakeAudioPlayer(super.id);

  final events = StreamController<PlaybackEventMessage>.broadcast();
  final data = StreamController<PlayerDataMessage>.broadcast();
  int loads = 0;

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
    events.add(
      PlaybackEventMessage(
        processingState: ProcessingStateMessage.ready,
        updateTime: DateTime.now(),
        updatePosition: Duration.zero,
        bufferedPosition: Duration.zero,
        duration: null,
        icyMetadata: null,
        currentIndex: 0,
        androidAudioSessionId: null,
      ),
    );
    return LoadResponse(duration: null);
  }

  @override
  Future<PlayResponse> play(PlayRequest request) async => PlayResponse();
  @override
  Future<PauseResponse> pause(PauseRequest request) async => PauseResponse();
  @override
  Future<SetVolumeResponse> setVolume(SetVolumeRequest request) async =>
      SetVolumeResponse();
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

class _FakeJustAudio extends JustAudioPlatform with MockPlatformInterfaceMixin {
  final players = <_FakeAudioPlayer>[];

  int get loads => players.fold(0, (total, p) => total + p.loads);

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async {
    final player = _FakeAudioPlayer(request.id);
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

class _FakeRepository extends Fake implements StationRepository {
  @override
  Future<void> addHistory(Station station) async {}
}

final _station = Station.fromJson({
  'stationuuid': 'abc',
  'name': 'Test Radio',
  'url': 'https://stream.test/live',
});

Future<void> _settle() => Future.delayed(const Duration(milliseconds: 50));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeConnectivity connectivity;
  late _FakeJustAudio justAudio;
  late ProviderContainer container;

  setUp(() async {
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

    connectivity = _FakeConnectivity();
    ConnectivityPlatform.instance = connectivity;
    justAudio = _FakeJustAudio();
    JustAudioPlatform.instance = justAudio;

    container = ProviderContainer(
      overrides: [
        stationRepositoryProvider.overrideWithValue(_FakeRepository()),
      ],
    );
    addTearDown(container.dispose);

    container.read(playbackProvider);
    await _settle();
    await container.read(playbackProvider.notifier).playStation(_station);
    await _settle();
  });

  test('does not resume after a pause made outside the app', () async {
    justAudio.players.last.setPlayingExternally(false);
    await _settle();

    connectivity.emit(ConnectivityResult.mobile);
    await _settle();

    expect(justAudio.loads, 1);
    expect(container.read(playbackProvider).isPlaying, isFalse);
  });

  test('resumes when the connection returns after being lost', () async {
    connectivity.emit(ConnectivityResult.none);
    await _settle();
    expect(container.read(playbackProvider).isPlaying, isFalse);

    connectivity.emit(ConnectivityResult.wifi);
    await _settle();

    expect(container.read(playbackProvider).isPlaying, isTrue);
    expect(container.read(playbackProvider).error, isNull);
  });

  test('keeps resuming after several connection losses', () async {
    for (var i = 0; i < 2; i++) {
      connectivity.emit(ConnectivityResult.none);
      await _settle();
      connectivity.emit(ConnectivityResult.wifi);
      await _settle();
    }

    expect(container.read(playbackProvider).isPlaying, isTrue);
  });

  test('resumes again if playback was restarted outside the app', () async {
    justAudio.players.last.setPlayingExternally(false);
    await _settle();
    justAudio.players.last.setPlayingExternally(true);
    await _settle();

    connectivity.emit(ConnectivityResult.none);
    await _settle();
    connectivity.emit(ConnectivityResult.wifi);
    await _settle();

    expect(container.read(playbackProvider).isPlaying, isTrue);
  });
}
