import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/station_model.dart';
import '../../../providers/playback_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../common/playback_badge.dart';

/// Grid item / card widget displaying a favorited radio station.
/// Renders the station favicon, name, country, and responds to tap actions
/// to trigger instant audio playback.
class FavoriteCard extends ConsumerWidget {
  final Station station;

  const FavoriteCard({super.key, required this.station});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    debugPrint("Building FavoriteCard");
    final bool isCurrent = ref.watch(
      playbackProvider.select(
        (p) => p.currentStation?.stationuuid == station.stationuuid,
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(right: 11.0),
      child: GestureDetector(
        onTap: () => ref.read(playbackProvider.notifier).playStation(station),
        child: SizedBox(
          width: 92,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Logo
              Expanded(
                child: PlaybackBadge(
                  stationuuid: station.stationuuid,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: context.colors.surfaceLight,
                    ),
                    foregroundDecoration: isCurrent
                        ? BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: context.colors.primary,
                              width: 3,
                            ),
                          )
                        : null,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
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
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: context.colors.textSecondary.withValues(
                                  alpha: 0.6,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              // Title
              Text(
                station.name.trim(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: context.colors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
