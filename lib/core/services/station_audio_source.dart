import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

import '../../models/station_model.dart';

/// The stream of [station].
AudioSource stationAudioSource(Station station) {
  final url = station.urlResolved.isNotEmpty
      ? station.urlResolved
      : station.url;

  return AudioSource.uri(Uri.parse(url));
}

/// [station] as the system notification shows it.
MediaItem stationMediaItem(Station station) => MediaItem(
  id: station.stationuuid,
  album: station.country.isNotEmpty ? station.country : 'Las Fuesas',
  title: station.name,
  artUri: station.favicon.isNotEmpty ? Uri.tryParse(station.favicon) : null,
);
