import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/services/hive_service.dart';
import 'package:las_fuesas/core/services/settings_service.dart';
import 'package:las_fuesas/models/country.dart';

class _Disk extends HiveService {
  final values = <String, String>{};

  @override
  String? getCacheValue(String key) => values[key];

  @override
  Future<void> putCacheValue(String key, String value) async =>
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
}
