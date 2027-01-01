import 'package:just_audio/just_audio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../models/night_sound.dart';
import '../repositories/station_repository.dart';
import '../services/api_service.dart';
import '../services/audio_coordinator.dart';
import '../services/favorites_service.dart';
import '../services/history_service.dart';
import '../services/hive_service.dart';
import '../services/reconnect_policy.dart';
import '../services/settings_service.dart';
import '../services/system_volume.dart';

part 'di_providers.g.dart';

/// Provider exposing the [HiveService] singleton.
@Riverpod(keepAlive: true)
HiveService hiveService(Ref ref) {
  return HiveService();
}

/// Provider exposing the [ApiService] implementation.
@Riverpod(keepAlive: true)
ApiService apiService(Ref ref) {
  return DioApiService(ref.watch(hiveServiceProvider));
}

/// Provider exposing the [FavoritesService] implementation.
@Riverpod(keepAlive: true)
FavoritesService favoritesService(Ref ref) {
  return HiveFavoritesService(ref.watch(hiveServiceProvider));
}

/// Provider exposing the [HistoryService] implementation.
@Riverpod(keepAlive: true)
HistoryService historyService(Ref ref) {
  return HiveHistoryService(ref.watch(hiveServiceProvider));
}

/// Provider exposing the [SettingsService] implementation.
@Riverpod(keepAlive: true)
SettingsService settingsService(Ref ref) {
  return HiveSettingsService(ref.watch(hiveServiceProvider));
}

/// Provider exposing the [StationRepository] implementation.
/// Resolves its dependent services using Riverpod's `ref.watch`.
@Riverpod(keepAlive: true)
StationRepository stationRepository(Ref ref) {
  return StationRepositoryImpl(ref.watch(apiServiceProvider));
}

/// Provider exposing how playback reconnects after a stream failure.
@Riverpod(keepAlive: true)
ReconnectPolicy reconnectPolicy(Ref ref) {
  return const ReconnectPolicy();
}

/// Provider exposing who sounds, and what the system sees of it. The app
/// overrides it with the one registered with the system on startup.
@Riverpod(keepAlive: true)
AudioCoordinator audioCoordinator(Ref ref) {
  return AudioCoordinator();
}

/// Provider exposing the volume of the device.
@Riverpod(keepAlive: true)
SystemVolume systemVolume(Ref ref) {
  return SystemVolume();
}

/// Provider exposing the picture the system shows for the night, if there is
/// one. The app overrides it with the one it saves on startup.
@Riverpod(keepAlive: true)
Uri? nightArtwork(Ref ref) {
  return null;
}

/// Provider exposing where each sound of the night comes from.
@Riverpod(keepAlive: true)
AudioSource Function(NightSound) nightSoundSource(Ref ref) {
  return (sound) => AudioSource.asset(sound.asset);
}
