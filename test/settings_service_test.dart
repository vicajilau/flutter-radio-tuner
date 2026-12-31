import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/services/hive_service.dart';
import 'package:las_fuesas/core/services/settings_service.dart';
import 'package:las_fuesas/models/country.dart';
import 'package:las_fuesas/models/night_sound.dart';
import 'package:las_fuesas/models/saved_mix.dart';

class _Disk extends HiveService {
  final values = <String, String>{};

  @override
  String? getSettingValue(String key) => values[key];

  @override
  Future<void> putSettingValue(String key, String value) async =>
      values[key] = value;
}

void main() {
  test('remembers the country, and forgets it', () async {
    final disk = _Disk();
    final settings = HiveSettingsService(disk);
    expect(settings.getSelectedCountry(), isNull);

    await settings.saveSelectedCountry(
      const Country(name: 'Spain', code: 'ES'),
    );
    // The format of the installations that already have one.
    expect(disk.values['selected_country'], 'ES:Spain');
    expect(settings.getSelectedCountry()?.name, 'Spain');

    await settings.saveSelectedCountry(null);
    expect(settings.getSelectedCountry(), isNull);
  });

  test('remembers the volume of each sound', () async {
    final settings = HiveSettingsService(_Disk());
    expect(settings.getSoundVolume('rain'), isNull);

    await settings.saveSoundVolume('rain', 0.4);

    expect(settings.getSoundVolume('rain'), 0.4);
    expect(settings.getSoundVolume('wind'), isNull);
  });

  test('remembers the night mix and its timer', () async {
    final settings = HiveSettingsService(_Disk());
    expect(settings.getNightMix(), isEmpty);
    expect(settings.getNightTimer(), isNull);

    await settings.saveNightMix({'rain', 'owls'});
    await settings.saveNightTimer(const Duration(minutes: 45));

    expect(settings.getNightMix(), {'rain', 'owls'});
    expect(settings.getNightTimer(), const Duration(minutes: 45));
  });

  test('keeps the saved mixes', () async {
    final disk = _Disk();
    final settings = HiveSettingsService(disk);
    expect(settings.getSavedMixes(), isEmpty);

    await settings.saveSavedMixes(const [
      SavedMix(
        number: 2,
        name: 'Siesta',
        timer: Duration(minutes: 15),
        volumes: {NightSound.rain: 0.4, NightSound.owls: 1},
      ),
    ]);
    final mix = settings.getSavedMixes().single;
    expect(mix.number, 2);
    expect(mix.name, 'Siesta');
    expect(mix.timer, const Duration(minutes: 15));
    expect(mix.volumes, {NightSound.rain: 0.4, NightSound.owls: 1.0});

    // One saved before mixes had a timer.
    disk.values['saved_mixes'] = '[{"number":1,"name":"","volumes":{}}]';
    expect(settings.getSavedMixes().single.timer, Duration.zero);

    disk.values['saved_mixes'] = '[{"number": "one"}]';
    expect(settings.getSavedMixes(), isEmpty);
  });
}
