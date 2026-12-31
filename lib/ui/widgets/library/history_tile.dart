import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/station_model.dart';
import '../../../providers/playback_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../common/surface_card.dart';
import '../common/playback_badge.dart';
import 'recent_station_sheet.dart';
import '../common/station_logo.dart';

/// List item / card widget displaying a recently played radio station in a compact format.
/// Tapping it resumes playback; holding it shows what else can be done.
class HistoryTile extends ConsumerWidget {
  final Station station;

  const HistoryTile({super.key, required this.station});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    debugPrint("Building HistoryTile");
    final bool isCurrent = ref.watch(
      playbackProvider.select(
        (p) => p.currentStation?.stationuuid == station.stationuuid,
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: GestureDetector(
        onTap: () => ref.read(playbackProvider.notifier).playStation(station),
        onLongPress: () => _showOptions(context),
        child: SurfaceCard(
          padding: const EdgeInsets.fromLTRB(5, 5, 12, 5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isCurrent ? context.colors.primary : Colors.transparent,
            width: 1.5,
          ),
          child: Row(
            children: [
              PlaybackBadge(
                stationuuid: station.stationuuid,
                borderRadius: BorderRadius.circular(8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: StationLogo(
                    station: station,
                    size: 32,
                    placeholder: const RadioPlaceholder(iconSize: 16),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(
                  station.name.trim(),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.colors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOptions(BuildContext context) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => RecentStationSheet(station: station),
    );
  }
}
