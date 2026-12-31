import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/station_model.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/playback_provider.dart';
import '../../core/theme/app_theme.dart';
import 'glass_container.dart';
import 'playback_badge.dart';

/// List tile widget representing a radio station in list views.
/// Renders favicon, title, tags, country code, votes count,
/// favorite toggle button, and a mini active visualizer bar if playing.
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
      padding: const EdgeInsets.only(bottom: 12.0),
      child: GestureDetector(
        onTap: () => ref.read(playbackProvider.notifier).playStation(station),
        child: GlassContainer(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          opacity: isCurrent ? 0.12 : 0.04,
          borderOpacity: isCurrent ? 0.25 : 0.08,
          border: isCurrent
              ? Border.all(
                  color: context.colors.primaryStart.withValues(alpha: 0.5),
                  width: 1.5,
                )
              : null,
          child: Row(
            children: [
              // Station Logo / Placeholder
              PlaybackBadge(
                stationuuid: station.stationuuid,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      colors: [
                        context.colors.surfaceLight,
                        isCurrent
                            ? context.colors.primaryStart.withValues(alpha: 0.3)
                            : context.colors.surface,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(
                      color: isCurrent
                          ? context.colors.primaryStart.withValues(alpha: 0.3)
                          : context.colors.textPrimary.withValues(alpha: 0.05),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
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
                                  ? context.colors.primaryStart
                                  : context.colors.textSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),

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
                            ? context.colors.primaryStart
                            : context.colors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      station.tags.isNotEmpty
                          ? station.tags
                                .split(',')
                                .take(3)
                                .join(', ')
                                .toLowerCase()
                          : (station.country.isNotEmpty
                                ? station.country
                                : 'Internet Radio'),
                      style: TextStyle(
                        fontSize: 12,
                        color: context.colors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (station.bitrate > 0) ...[
                          _buildBadge(context, '${station.bitrate} kbps'),
                          const SizedBox(width: 8),
                        ],
                        Icon(
                          Icons.thumb_up_alt_outlined,
                          size: 11,
                          color: context.colors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          station.votes.toString(),
                          style: TextStyle(
                            fontSize: 11,
                            color: context.colors.textMuted,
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

  Widget _buildBadge(BuildContext context, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: context.colors.textPrimary.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: context.colors.textPrimary.withValues(alpha: 0.05),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w600,
          color: context.colors.textSecondary,
        ),
      ),
    );
  }
}
