import '../../models/country.dart';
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
}

/// [SettingsService] on top of Hive.
class HiveSettingsService implements SettingsService {
  HiveSettingsService(this._hiveService);

  static const _countryKey = 'selected_country';

  final HiveService _hiveService;

  // Stored as "ES:Spain".
  @override
  Country? getSelectedCountry() {
    final value = _hiveService.getCacheValue(_countryKey);
    if (value == null || value.length < 3) return null;
    return Country(code: value.substring(0, 2), name: value.substring(3));
  }

  @override
  Future<void> saveSelectedCountry(Country? country) =>
      _hiveService.putCacheValue(
        _countryKey,
        country == null ? '' : '${country.code}:${country.name}',
      );

  @override
  double? getSoundVolume(String name) =>
      double.tryParse(_hiveService.getCacheValue('volume_$name') ?? '');

  @override
  Future<void> saveSoundVolume(String name, double volume) =>
      _hiveService.putCacheValue('volume_$name', '$volume');
}
