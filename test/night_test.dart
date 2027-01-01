import 'package:audio_service/audio_service.dart' as service;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/services/night_player.dart';
import 'package:las_fuesas/providers/night_provider.dart';
import 'package:las_fuesas/providers/playback_provider.dart';
import 'package:las_fuesas/providers/saved_mixes_provider.dart';

import 'support/fake_platforms.dart';
import 'support/fake_settings.dart';
import 'support/fake_system_volume.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeJustAudio audio;
  late ProviderContainer container;
  late FakeSettings settings;

  Night night() => container.read(nightProvider.notifier);
  NightState heard() => container.read(nightProvider);
  SavedMixList mixes() => container.read(savedMixListProvider.notifier);
  List<SavedMix> saved() => container.read(savedMixListProvider);
  void save() => mixes().add(heard().heard, timer: heard().timer);
  PlaybackState radio() => container.read(playbackProvider);
  service.PlaybackState seen() =>
      container.read(audioCoordinatorProvider).playbackState.value;

  setUp(() async {
    settings = FakeSettings()..volumes['wind'] = 0.3;
    final playback = await startPlayback(
      overrides: [
        settingsServiceProvider.overrideWithValue(settings),
        nightArtworkProvider.overrideWithValue(Uri.file('/night.jpg')),
        nightSoundSourceProvider.overrideWithValue(
          (sound) =>
              AudioSource.uri(Uri.parse('https://night.test/${sound.name}')),
        ),
      ],
    );
    container = playback.container;
    audio = playback.audio;
    await night().enter(title: 'Night');
    await settle();
  });

  test('shows the picture of the night to the system', () async {
    night().toggle(NightSound.rain);
    await settle();

    final item = container.read(audioCoordinatorProvider).mediaItem.value;
    expect(item?.artUri, Uri.file('/night.jpg'));
  });

  test('shows the countdown to the system as progress', () async {
    service.MediaItem? item() =>
        container.read(audioCoordinatorProvider).mediaItem.value;

    night().toggle(NightSound.rain);
    await settle();
    expect(item()?.duration, Night.defaultTimer);
    expect(seen().updatePosition, Duration.zero);

    night().setTimer(const Duration(minutes: 15));
    expect(item()?.duration, const Duration(minutes: 15));

    night().setTimer(null);
    expect(item()?.duration, isNull);
  });

  test('silences the radio, and brings it back on leaving', () async {
    expect(radio().isPlaying, isFalse);
    expect(radio().currentStation, testStation);

    await night().leave();
    await settle();

    expect(radio().isPlaying, isTrue);
    expect(seen().playing, isTrue);
  });

  test(
    'shows the volume bar of the system, which it has no slider for',
    () async {
      final device = container.read(systemVolumeProvider) as FakeSystemVolume;
      expect(device.isBarShown, isTrue);

      await night().leave();

      expect(device.isBarShown, isFalse);
    },
  );

  test('leaves the radio quiet if the system stops the sounds', () async {
    night().toggle(NightSound.rain);
    await settle();
    await container.read(audioCoordinatorProvider).stop();
    await night().leave();
    await settle();

    expect(radio().isPlaying, isFalse);
    expect(radio().currentStation, testStation);
  });

  test('keeps the buttons of headphones from the radio meanwhile', () async {
    await container.read(audioCoordinatorProvider).play();
    await settle();

    expect(radio().isPlaying, isFalse);
  });

  test('combines sounds, and shows them to the system', () async {
    night().toggle(NightSound.rain);
    night().toggle(NightSound.frogs);
    await settle();

    expect(heard().sounds, {NightSound.rain, NightSound.frogs});
    expect(seen().playing, isTrue);
    expect(heard().secondsLeft, Night.defaultTimer.inSeconds);

    night().toggle(NightSound.rain);
    night().toggle(NightSound.frogs);
    await settle();

    expect(heard().secondsLeft, 0);
    expect(seen().processingState, service.AudioProcessingState.idle);
  });

  test('pauses and resumes from the notification', () async {
    night().toggle(NightSound.rain);
    await settle();
    final handler = container.read(audioCoordinatorProvider);

    await handler.pause();
    await settle();
    expect(heard().isPaused, isTrue);
    expect(seen().playing, isFalse);

    await handler.play();
    await settle();
    expect(heard().isSounding, isTrue);
    expect(seen().playing, isTrue);
    expect(radio().isPlaying, isFalse);
  });

  test('keeps the volume of each sound', () async {
    night().toggle(NightSound.wind);
    night().toggle(NightSound.rain);
    await settle();
    expect(heard().volumeOf(NightSound.wind), 0.3);
    expect(heard().volumeOf(NightSound.rain), 1);

    night().setVolume(NightSound.rain, 0.5);
    await night().saveVolume(NightSound.rain);
    await Future<void>.delayed(NightPlayer.fadeIn + const Duration(seconds: 1));

    expect(settings.volumes['rain'], 0.5);
    final volumes = audio.players.map((player) => player.volume);
    expect(volumes, contains(0.5 * NightSound.rain.gain));
    expect(volumes, contains(0.3 * NightSound.wind.gain));
  });

  test('brings the sounds in and out little by little', () async {
    night().toggle(NightSound.rain);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final rain = audio.players.last;
    expect(rain.volume, inExclusiveRange(0, NightSound.rain.gain));

    await Future<void>.delayed(NightPlayer.fadeIn);
    expect(rain.volume, closeTo(NightSound.rain.gain, 0.001));

    night().toggle(NightSound.rain);
    await Future<void>.delayed(
      NightPlayer.fadeOut + const Duration(seconds: 1),
    );
    expect(rain.volume, 0);
  });

  test('remembers what was heard, and the timer', () async {
    night().toggle(NightSound.rain);
    night().toggle(NightSound.owls);
    night().toggle(NightSound.wind);
    night().toggle(NightSound.wind);
    night().setTimer(null);
    await night().leave();

    expect(settings.mix, {'rain', 'owls'});
    expect(settings.timer, Duration.zero);

    await night().enter(title: 'Night');
    night().playLastMix();
    await settle();
    expect(heard().sounds, {NightSound.rain, NightSound.owls});
    expect(heard().secondsLeft, 0);
  });

  test('brings the radio back even if reopened while leaving', () async {
    night().toggle(NightSound.rain);
    await settle();

    final leaving = night().leave();
    await night().enter(title: 'Night');
    await leaving;
    expect(radio().isPlaying, isFalse);

    await night().leave();
    await settle();
    expect(radio().isPlaying, isTrue);
  });

  test('saves mixes with their volumes, and plays them', () async {
    night().toggle(NightSound.rain);
    night().setVolume(NightSound.rain, 0.4);
    night().toggle(NightSound.owls);
    night().setTimer(const Duration(minutes: 15));
    save();
    final mix = saved().single;
    expect(mix.number, 1);
    expect(heard().isPlayingMix(mix), isTrue);

    night().toggle(NightSound.owls);
    night().toggle(NightSound.stream);
    night().setVolume(NightSound.rain, 1);
    night().setTimer(null);
    expect(heard().isPlayingMix(mix), isFalse);

    night().playMix(mix);
    await settle();
    expect(heard().sounds, {NightSound.rain, NightSound.owls});
    expect(heard().volumeOf(NightSound.rain), 0.4);
    expect(settings.volumes['rain'], 0.4);
    expect(heard().secondsLeft, 15 * 60);
  });

  test('renames, overwrites and deletes mixes', () async {
    night().toggle(NightSound.rain);
    save();
    save();
    expect(settings.mixes.map((mix) => mix.number), [1, 2]);

    mixes().rename(1, 'Siesta');
    night().toggle(NightSound.wind);
    mixes().replace(1, heard().heard, timer: heard().timer);
    expect(settings.mixes.first.name, 'Siesta');
    expect(settings.mixes.first.volumes.keys, {
      NightSound.rain,
      NightSound.wind,
    });

    mixes().delete(1);
    expect(settings.mixes.single.number, 2);
  });

  test('stops everything when the time is up, radio included', () async {
    night().toggle(NightSound.rain);
    night().setTimer(const Duration(seconds: 1));
    await Future<void>.delayed(const Duration(milliseconds: 1300));

    expect(heard().sounds, isEmpty);
    expect(seen().playing, isFalse);

    await night().leave();
    await settle();
    expect(radio().isPlaying, isFalse);
  });
}
