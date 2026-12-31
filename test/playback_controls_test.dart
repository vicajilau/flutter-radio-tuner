import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/providers/playback_provider.dart';
import 'package:las_fuesas/providers/volume_provider.dart';

import 'support/fake_platforms.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('mutes and goes back to the volume it had', () async {
    final (:container, audio: _, connectivity: _) = await startPlayback();
    final volume = container.read(volumeProvider.notifier);
    volume.set(0.4);

    volume.toggleMute();
    expect(container.read(volumeProvider).isMuted, isTrue);

    volume.toggleMute();
    expect(container.read(volumeProvider).level, 0.4);
  });

  test('pauses and plays again', () async {
    final (:container, audio: _, connectivity: _) = await startPlayback();
    final playback = container.read(playbackProvider.notifier);

    playback.togglePlay();
    await settle();
    expect(container.read(playbackProvider).isPlaying, isFalse);

    playback.togglePlay();
    await settle();
    expect(container.read(playbackProvider).isPlaying, isTrue);
  });

  test('stopping leaves no station', () async {
    final (:container, audio: _, connectivity: _) = await startPlayback();

    await container.read(playbackProvider.notifier).stopRadio();

    expect(container.read(playbackProvider).currentStation, isNull);
  });

  test('the sleep timer pauses the radio and keeps the volume', () async {
    final (:container, :audio, connectivity: _) = await startPlayback();
    final playback = container.read(playbackProvider.notifier);

    playback.startSleepTimer(const Duration(seconds: 1));
    expect(container.read(playbackProvider).sleepTimeFormatted, '00:01');
    // The countdown and then the fade out.
    await Future<void>.delayed(const Duration(seconds: 3));

    final state = container.read(playbackProvider);
    expect(state.isPlaying, isFalse);
    expect(state.isSleepTimerActive, isFalse);
    // The next playback starts at the volume it had.
    expect(audio.players.last.volume, 1.0);
  });

  test('leaves the loudness to the volume of the device', () async {
    final (:container, :audio, connectivity: _) = await startPlayback();

    container.read(volumeProvider.notifier).set(0.4);
    await container
        .read(playbackProvider.notifier)
        .playStation(testStation, forceReload: true);
    await settle();

    // Lowering the player too would apply it twice.
    expect(audio.players.last.volume, 1.0);
  });
}
