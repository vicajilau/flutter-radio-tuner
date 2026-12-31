import 'package:las_fuesas/core/services/settings_service.dart';
import 'package:las_fuesas/models/country.dart';
import 'package:las_fuesas/models/saved_mix.dart';

/// Choices kept in memory.
class FakeSettings implements SettingsService {
  final volumes = <String, double>{};
  var mix = <String>{};
  var mixes = <SavedMix>[];
  Duration? timer;
  Country? country;

  @override
  Country? getSelectedCountry() => country;

  @override
  Future<void> saveSelectedCountry(Country? selected) async =>
      country = selected;

  @override
  double? getSoundVolume(String name) => volumes[name];

  @override
  Future<void> saveSoundVolume(String name, double volume) async =>
      volumes[name] = volume;

  @override
  Set<String> getNightMix() => mix;

  @override
  Future<void> saveNightMix(Set<String> names) async => mix = names;

  @override
  Duration? getNightTimer() => timer;

  @override
  Future<void> saveNightTimer(Duration duration) async => timer = duration;

  @override
  List<SavedMix> getSavedMixes() => mixes;

  @override
  Future<void> saveSavedMixes(List<SavedMix> saved) async => mixes = saved;
}
