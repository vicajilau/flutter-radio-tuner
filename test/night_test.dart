import 'package:audio_service/audio_service.dart' as service;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:las_fuesas/core/di/di_providers.dart';
import 'package:las_fuesas/core/services/settings_service.dart';
import 'package:las_fuesas/models/country.dart';
import 'package:las_fuesas/providers/night_provider.dart';
import 'package:las_fuesas/providers/playback_provider.dart';

import 'support/fake_platforms.dart';

class _Settings implements SettingsService {
  final volumes = <String, double>{'wind': 0.3};

  @override
  Country? getSelectedCountry() => null;

  @override
  Future<void> saveSelectedCountry(Country? country) async {}

  @override
  double? getSoundVolume(String name) => volumes[name];

  @override
  Future<void> saveSoundVolume(String name, double volume) async =>
      volumes[name] = volume;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeJustAudio audio;
  late ProviderContainer container;
  late _Settings settings;

  Night night() => container.read(nightProvider.notifier);
  NightState heard() => container.read(nightProvider);
  PlaybackState radio() => container.read(playbackProvider);
  service.PlaybackState seen() =>
      container.read(radioAudioHandlerProvider).playbackState.value;

  setUp(() async {
    settings = _Settings();
    final playback = await startPlayback(
      overrides: [
        settingsServiceProvider.overrideWithValue(settings),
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

  test('silences the radio, and brings it back on leaving', () async {
    expect(radio().isPlaying, isFalse);
    expect(radio().currentStation, testStation);

    await night().leave();
    await settle();

    expect(radio().isPlaying, isTrue);
    expect(seen().playing, isTrue);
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
    final handler = container.read(radioAudioHandlerProvider);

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
    await settle();

    expect(settings.volumes['rain'], 0.5);
    expect(audio.players.map((player) => player.volume), contains(0.5));
    expect(audio.players.map((player) => player.volume), contains(0.3));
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
