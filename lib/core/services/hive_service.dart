import 'package:hive_ce_flutter/hive_flutter.dart';

/// Service responsible for Hive database lifecycle, box access, and initialization.
/// Encapsulates all Hive direct database calls to enable cleaner dependency injection,
/// decoupling implementation details, and robust unit testing.
class HiveService {
  /// Name of the box storing favorite stations.
  static const String favoritesBoxName = 'favorite_stations';

  /// Name of the box storing recently played history.
  static const String historyBoxName = 'played_history_stations';

  /// Name of the box storing cached API responses.
  static const String cacheBoxName = 'radio_api_cache';

  /// Name of the box storing the choices of the user.
  static const String settingsBoxName = 'settings';

  /// Initializes the Hive database and opens the default storage boxes.
  Future<void> initialize() async {
    await Hive.initFlutter();
    await Hive.openBox<String>(favoritesBoxName);
    await Hive.openBox<String>(historyBoxName);
    await Hive.openBox<String>(cacheBoxName);
    await Hive.openBox<String>(settingsBoxName);
    await moveSettingsOutOfCache();
  }

  /// Choices used to be kept among the cached responses, where emptying the
  /// cache would have lost them.
  Future<void> moveSettingsOutOfCache() async {
    const keys = {
      'selected_country',
      'night_mix',
      'night_timer',
      'saved_mixes',
    };
    final cache = Hive.box<String>(cacheBoxName);
    final settings = Hive.box<String>(settingsBoxName);
    final moved = [
      for (final key in cache.keys.whereType<String>())
        if (keys.contains(key) || key.startsWith('volume_')) key,
    ];
    for (final key in moved) {
      if (cache.get(key) case final value? when !settings.containsKey(key)) {
        await settings.put(key, value);
      }
      await cache.delete(key);
    }
  }

  // --- Favorites Box Operations ---

  /// Gets all values from the favorites box.
  List<String> getFavoritesValues() {
    if (!Hive.isBoxOpen(favoritesBoxName)) return [];
    return Hive.box<String>(favoritesBoxName).values.toList();
  }

  /// Puts a station into the favorites box.
  Future<void> putFavorite(String key, String value) async {
    if (!Hive.isBoxOpen(favoritesBoxName)) return;
    await Hive.box<String>(favoritesBoxName).put(key, value);
  }

  /// Deletes a station from the favorites box.
  Future<void> deleteFavorite(String key) async {
    if (!Hive.isBoxOpen(favoritesBoxName)) return;
    await Hive.box<String>(favoritesBoxName).delete(key);
  }

  /// Clears all entries from the favorites box.
  Future<void> clearFavorites() async {
    if (!Hive.isBoxOpen(favoritesBoxName)) return;
    await Hive.box<String>(favoritesBoxName).clear();
  }

  // --- History Box Operations ---

  /// Gets a value from the history box.
  String? getHistoryValue(String key) {
    if (!Hive.isBoxOpen(historyBoxName)) return null;
    return Hive.box<String>(historyBoxName).get(key);
  }

  /// Puts a value into the history box.
  Future<void> putHistoryValue(String key, String value) async {
    if (!Hive.isBoxOpen(historyBoxName)) return;
    await Hive.box<String>(historyBoxName).put(key, value);
  }

  // --- Cache Box Operations ---

  /// Gets a value from the cache box.
  String? getCacheValue(String key) {
    if (!Hive.isBoxOpen(cacheBoxName)) return null;
    return Hive.box<String>(cacheBoxName).get(key);
  }

  /// Puts a value into the cache box.
  Future<void> putCacheValue(String key, String value) async {
    if (!Hive.isBoxOpen(cacheBoxName)) return;
    await Hive.box<String>(cacheBoxName).put(key, value);
  }

  // --- Settings Box Operations ---

  /// Gets a value from the settings box.
  String? getSettingValue(String key) {
    if (!Hive.isBoxOpen(settingsBoxName)) return null;
    return Hive.box<String>(settingsBoxName).get(key);
  }

  /// Puts a value into the settings box.
  Future<void> putSettingValue(String key, String value) async {
    if (!Hive.isBoxOpen(settingsBoxName)) return;
    await Hive.box<String>(settingsBoxName).put(key, value);
  }
}
