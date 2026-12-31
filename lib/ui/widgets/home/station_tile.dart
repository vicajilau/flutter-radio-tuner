import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/station_model.dart';
import '../../../providers/favorites_provider.dart';
import '../../../providers/playback_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../extensions/country_l10n.dart';
import '../common/playback_badge.dart';

/// List tile widget representing a radio station in list views.
/// Renders favicon, title, country, tags, votes count,
/// favorite toggle button, and the playback state on the logo.
class StationTile extends ConsumerWidget {
  final Station station;

  const StationTile({super.key, required this.station});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isCurrent = ref.watch(
      playbackProvider.select(
        (p) => p.currentStation?.stationuuid == station.stationuuid,
      ),
    );
    final bool isFavorited = ref.watch(
      favoritesProvider.select(
        (s) => s.favorites.any((f) => f.stationuuid == station.stationuuid),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 4.0),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => ref.read(playbackProvider.notifier).playStation(station),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: isCurrent
                ? context.colors.primary.withValues(alpha: 0.12)
                : null,
          ),
          child: Row(
            children: [
              // Station Logo / Placeholder
              PlaybackBadge(
                stationuuid: station.stationuuid,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: context.colors.surfaceLight,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      station.favicon,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Center(
                          child: Text(
                            station.name.isNotEmpty
                                ? station.name[0].toUpperCase()
                                : 'R',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: isCurrent
                                  ? context.colors.primary
                                  : context.colors.textSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      station.name.trim(),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: isCurrent
                            ? context.colors.primary
                            : context.colors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            _details(context),
                            style: TextStyle(
                              fontSize: 12,
                              color: context.colors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Icon(
                          Icons.thumb_up_alt_outlined,
                          size: 12,
                          color: context.colors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          station.votes.toString(),
                          style: TextStyle(
                            fontSize: 12,
                            color: context.colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Favorite button
              IconButton(
                icon: Icon(
                  isFavorited ? Icons.favorite : Icons.favorite_border,
                  color: isFavorited
                      ? Colors.redAccent
                      : context.colors.textMuted,
                  size: 20,
                ),
                onPressed: () => ref
                    .read(favoritesProvider.notifier)
                    .toggleFavorite(station),
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(8),
                splashRadius: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Country and first genres of the station.
  String _details(BuildContext context) {
    final tags = station.tagList.take(2).join(', ').toLowerCase();
    final country = context.countryName(station.countrycode, station.country);
    final parts = [country, tags].where((part) => part.isNotEmpty);
    return parts.isEmpty ? 'Internet Radio' : parts.join(' · ');
  }
}
