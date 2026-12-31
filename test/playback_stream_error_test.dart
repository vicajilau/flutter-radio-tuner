import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/services/reconnect_policy.dart';
import 'package:las_fuesas/providers/playback_provider.dart';

import 'support/fake_platforms.dart';

const _policy = ReconnectPolicy(
  maxAttempts: 3,
  delay: Duration(milliseconds: 100),
  stablePeriod: Duration(milliseconds: 500),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeJustAudio audio;
  late ProviderContainer container;

  PlaybackState state() => container.read(playbackProvider);
  Future<void> waitForRetry() =>
      Future<void>.delayed(const Duration(milliseconds: 250));

  setUp(() async {
    final playback = await startPlayback(policy: _policy);
    container = playback.container;
    audio = playback.audio;
  });

  test('reloads the station when the stream fails', () async {
    audio.players.last.failStream();
    await waitForRetry();

    expect(audio.loads, 2);
    expect(state().isPlaying, isTrue);
    expect(state().error, isNull);
  });

  test('reloads the station when the server ends the stream', () async {
    audio.players.last.endStream();
    await waitForRetry();

    expect(audio.loads, 2);
  });

  test('shows an error after too many consecutive failures', () async {
    for (var i = 0; i < 4; i++) {
      audio.players.last.failStream();
      await waitForRetry();
    }

    expect(audio.loads, 4);
    expect(state().error, PlaybackError.streamOffline);
    expect(state().isPlaying, isFalse);
    expect(state().isBuffering, isFalse);
  });

  test('counts attempts anew after playing steadily', () async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      audio.players.last.failStream();
      await waitForRetry();
    }

    expect(audio.loads, 6);
    expect(state().error, isNull);
  });

  test('does not reload if paused while waiting to retry', () async {
    audio.players.last.failStream();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    container.read(playbackProvider.notifier).togglePlay();
    await waitForRetry();

    expect(audio.loads, 1);
    expect(state().isPlaying, isFalse);
  });

  test(
    'loads the station again when play is pressed after giving up',
    () async {
      for (var i = 0; i < 4; i++) {
        audio.players.last.failStream();
        await waitForRetry();
      }

      container.read(playbackProvider.notifier).togglePlay();
      await waitForRetry();

      expect(audio.loads, 5);
      expect(state().error, isNull);
      expect(state().isPlaying, isTrue);
    },
  );

  test('tries again a station that fails to load', () async {
    audio.failingLoads = 2;

    await container
        .read(playbackProvider.notifier)
        .playStation(testStation, forceReload: true);
    await waitForRetry();

    expect(audio.loads, 4);
    expect(state().isPlaying, isTrue);
    expect(state().error, isNull);
  });

  test('gives up on a station that never loads', () async {
    audio.failingLoads = 10;

    await container
        .read(playbackProvider.notifier)
        .playStation(testStation, forceReload: true);
    await waitForRetry();

    // The first time and three more.
    expect(audio.loads, 5);
    expect(state().error, PlaybackError.streamOffline);
    expect(state().isBuffering, isFalse);
  });

  test('stops trying a station that fails to load once stopped', () async {
    audio.failingLoads = 10;
    final playback = container.read(playbackProvider.notifier);

    final loading = playback.playStation(testStation, forceReload: true);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await playback.stopRadio();
    await loading;

    expect(audio.loads, 2);
    expect(state().currentStation, isNull);
    expect(state().error, isNull);
  });
}
