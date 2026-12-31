import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/station_model.dart';
import '../../extensions/country_l10n.dart';

/// What is playing: the song and its artist when the station sends them, with
/// the station below. Otherwise, the station itself.
class NowPlayingTitles extends StatelessWidget {
  const NowPlayingTitles({super.key, required this.station, this.trackTitle});

  final Station station;
  final String? trackTitle;

  @override
  Widget build(BuildContext context) {
    final track = (trackTitle ?? '').trim();
    // Stations usually send "Artist - Song".
    final separator = track.indexOf(' - ');
    final artist = separator > 0 ? track.substring(0, separator).trim() : '';
    final song = separator > 0 ? track.substring(separator + 3).trim() : track;

    final secondary = TextStyle(
      color: context.colors.textSecondary,
      fontSize: 17,
    );
    final detail = TextStyle(color: context.colors.textSecondary, fontSize: 13);

    return Column(
      children: [
        Text(
          song.isEmpty ? station.name.trim() : song,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: context.colors.textPrimary,
          ),
        ),
        if (artist.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            artist,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: secondary,
          ),
        ],
        const SizedBox(height: 10),
        Text(
          song.isEmpty ? _origin(context) : station.name.trim(),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: detail,
        ),
      ],
    );
  }

  /// Country and language of the station.
  String _origin(BuildContext context) => [
    if (station.country.isNotEmpty)
      context.countryName(station.countrycode, station.country),
    if (station.language.isNotEmpty) station.language.split(',').first,
  ].join(' • ');
}
