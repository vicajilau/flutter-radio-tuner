import 'package:audio_service/audio_service.dart' as service;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/services/radio_audio_handler.dart';
import 'package:las_fuesas/core/services/reconnect_policy.dart';
import 'package:las_fuesas/providers/playback_provider.dart';

import 'support/fake_platforms.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeJustAudio audio;
  late ProviderContainer container;
  late RadioAudioHandler handler;

  PlaybackState state() => container.read(playbackProvider);
  // The state of audio_service is also called PlaybackState.
  service.PlaybackState seen() => handler.playbackState.value;

  setUp(() async {
    final playback = await startPlayback(
      policy: const ReconnectPolicy(delay: Duration(milliseconds: 300)),
    );
    container = playback.container;
    audio = playback.audio;
    handler = container.read(radioAudioHandlerProvider);
  });

  test('tells the system what is playing', () {
    expect(handler.mediaItem.value?.title, testStation.name);
    expect(seen().playing, isTrue);
    expect(seen().processingState, service.AudioProcessingState.ready);
    expect(seen().controls, [
      service.MediaControl.pause,
      service.MediaControl.stop,
    ]);
  });

  test('pauses and resumes from the notification', () async {
    await handler.pause();
    await settle();
    expect(state().isPlaying, isFalse);
    expect(seen().playing, isFalse);
    expect(seen().controls.first, service.MediaControl.play);

    await handler.play();
    await settle();
    expect(state().isPlaying, isTrue);
    expect(seen().playing, isTrue);
  });

  test('stops from the notification', () async {
    await handler.stop();
    await settle();

    expect(state().isPlaying, isFalse);
    expect(seen().processingState, service.AudioProcessingState.idle);
    expect(audio.loads, 1);
  });

  test('keeps the service while a failed stream is tried again', () async {
    final states = <service.AudioProcessingState>[];
    final subscription = handler.playbackState.listen(
      (state) => states.add(state.processingState),
    );
    addTearDown(subscription.cancel);

    audio.players.last.failStream();
    await settle();
    await Future<void>.delayed(const Duration(milliseconds: 500));

    expect(states, isNot(contains(service.AudioProcessingState.idle)));
    expect(seen().playing, isTrue);
  });

  test('lets the service go once it gives up', () async {
    audio.failingLoads = 10;

    await container
        .read(playbackProvider.notifier)
        .playStation(testStation, forceReload: true);

    expect(state().error, PlaybackError.streamOffline);
    expect(seen().processingState, service.AudioProcessingState.idle);
  });
}
