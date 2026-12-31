import 'dart:convert';

import '../../models/country.dart';
import '../../models/saved_mix.dart';
import 'hive_service.dart';

/// Choices of the user that are remembered between launches.
abstract class SettingsService {
  /// The country chosen as filter. Null for all of them.
  Country? getSelectedCountry();

  /// Stores the country filter. Null removes it.
  Future<void> saveSelectedCountry(Country? country);

  /// How loud the sound called [name] was left, from 0 to 1. Null if it was
  /// never changed.
  double? getSoundVolume(String name);

  Future<void> saveSoundVolume(String name, double volume);

  /// The names of the sounds that were last heard together.
  Set<String> getNightMix();

  Future<void> saveNightMix(Set<String> names);

  /// The chosen time until the sounds stop, zero for never. Null if none was
  /// ever chosen.
  Duration? getNightTimer();

  Future<void> saveNightTimer(Duration duration);

  /// The mixes of sounds the user keeps.
  List<SavedMix> getSavedMixes();

  Future<void> saveSavedMixes(List<SavedMix> mixes);
}

/// [SettingsService] on top of Hive.
class HiveSettingsService implements SettingsService {
  HiveSettingsService(this._hiveService);

  static const _countryKey = 'selected_country';

  final HiveService _hiveService;

  // Stored as "ES:Spain".
  @override
  Country? getSelectedCountry() {
    final value = _hiveService.getSettingValue(_countryKey);
    if (value == null || value.length < 3) return null;
    return Country(code: value.substring(0, 2), name: value.substring(3));
  }

  @override
  Future<void> saveSelectedCountry(Country? country) =>
      _hiveService.putSettingValue(
        _countryKey,
        country == null ? '' : '${country.code}:${country.name}',
      );

  @override
  double? getSoundVolume(String name) =>
      double.tryParse(_hiveService.getSettingValue('volume_$name') ?? '');

  @override
  Future<void> saveSoundVolume(String name, double volume) =>
      _hiveService.putSettingValue('volume_$name', '$volume');

  @override
  Set<String> getNightMix() =>
      _hiveService.getSettingValue('night_mix')?.split(',').toSet() ?? const {};

  @override
  Future<void> saveNightMix(Set<String> names) =>
      _hiveService.putSettingValue('night_mix', names.join(','));

  @override
  Duration? getNightTimer() {
    final seconds = int.tryParse(
      _hiveService.getSettingValue('night_timer') ?? '',
    );
    return seconds == null ? null : Duration(seconds: seconds);
  }

  @override
  Future<void> saveNightTimer(Duration duration) =>
      _hiveService.putSettingValue('night_timer', '${duration.inSeconds}');

  @override
  List<SavedMix> getSavedMixes() {
    final value = _hiveService.getSettingValue('saved_mixes');
    if (value == null) return const [];
    final Object? json = jsonDecode(value);
    if (json is! List<Object?>) return const [];
    return [for (final item in json) ?SavedMix.fromJson(item)];
  }

  @override
  Future<void> saveSavedMixes(List<SavedMix> mixes) =>
      _hiveService.putSettingValue(
        'saved_mixes',
        jsonEncode([for (final mix in mixes) mix.toJson()]),
      );
}
