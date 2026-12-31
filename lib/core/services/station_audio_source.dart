import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../../models/station_model.dart';

/// The stream of [station], described as the system notification shows it.
AudioSource stationAudioSource(Station station) {
  final url = station.urlResolved.isNotEmpty
      ? station.urlResolved
      : station.url;

  return AudioSource.uri(
    Uri.parse(url),
    tag: MediaItem(
      id: station.stationuuid,
      album: station.country.isNotEmpty ? station.country : 'Las Fuesas',
      title: station.name,
      artUri: station.favicon.isNotEmpty ? Uri.tryParse(station.favicon) : null,
    ),
  );
}
