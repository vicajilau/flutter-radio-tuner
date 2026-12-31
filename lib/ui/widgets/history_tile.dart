import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/station_model.dart';
import '../../providers/browser_provider.dart';
import '../../providers/playback_provider.dart';
import '../../core/extensions/context_l10n.dart';
import '../../core/theme/app_theme.dart';
import 'surface_card.dart';
import 'playback_badge.dart';

/// List item / card widget displaying a recently played radio station in a compact format.
/// Tapping it resumes playback; holding it takes it out of the list.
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
        onLongPress: () => _remove(context, ref),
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
                  child: Image.network(
                    station.favicon,
                    width: 32,
                    height: 32,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 32,
                        height: 32,
                        color: context.colors.surfaceLight,
                        child: Center(
                          child: Icon(
                            Icons.radio,
                            size: 16,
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

  void _remove(BuildContext context, WidgetRef ref) {
    // Read now: this tile is gone by the time undo is pressed.
    final browser = ref.read(browserProvider.notifier);
    final previous = ref.read(browserProvider).historyStations;
    final messenger = ScaffoldMessenger.of(context);

    HapticFeedback.mediumImpact();
    browser.removeFromHistory(station);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.removedFromRecent(station.name.trim())),
          duration: const Duration(seconds: 4),
          persist: false,
          action: SnackBarAction(
            label: context.l10n.undo,
            onPressed: () => browser.restoreHistory(previous),
          ),
        ),
      );
  }
}
