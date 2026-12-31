import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/extensions/context_l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/station_model.dart';
import '../../../providers/favorites_provider.dart';
import '../../../providers/playback_provider.dart';
import '../sleep_timer_sheet.dart';

/// Buttons to play, stop, mark as favorite, open the web page of the station
/// and set the sleep timer.
class PlayerControls extends ConsumerWidget {
  final Station station;

  const PlayerControls({super.key, required this.station});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final radioState = ref.watch(playbackProvider);
    final isPlaying = radioState.isPlaying;
    final isBuffering = radioState.isBuffering;
    final isFavorited = ref
        .watch(favoritesProvider)
        .favorites
        .any((s) => s.stationuuid == station.stationuuid);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 1. Web page of the station
          _WebsiteButton(station: station),

          // 2. Stop Button
          IconButton(
            icon: Icon(
              Icons.stop_rounded,
              color: context.colors.textSecondary,
              size: 32,
            ),
            onPressed: () {
              ref.read(playbackProvider.notifier).stopRadio();
              Navigator.pop(context);
            },
          ),

          // 3. Center Large Play/Pause Toggle
          GestureDetector(
            onTap: () => ref.read(playbackProvider.notifier).togglePlay(),
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.colors.accent,
                boxShadow: [
                  BoxShadow(
                    color: context.colors.accent.withValues(alpha: 0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: isBuffering
                  ? const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Icon(
                      isPlaying ? Icons.pause : Icons.play_arrow,
                      color: Colors.white,
                      size: 40,
                    ),
            ),
          ),

          // 4. Favorite Toggle
          IconButton(
            icon: Icon(
              isFavorited ? Icons.favorite : Icons.favorite_border,
              color: isFavorited
                  ? Colors.redAccent
                  : context.colors.textSecondary,
              size: 28,
            ),
            onPressed: () =>
                ref.read(favoritesProvider.notifier).toggleFavorite(station),
          ),

          // 5. Sleep Timer Button
          IconButton(
            icon: Icon(
              radioState.isSleepTimerActive
                  ? Icons.alarm_on
                  : Icons.alarm_add_outlined,
              color: radioState.isSleepTimerActive
                  ? context.colors.secondary
                  : context.colors.textSecondary,
              size: 26,
            ),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: Colors.transparent,
                builder: (context) => const SleepTimerSheet(),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Opens the web page of the station in the browser.
class _WebsiteButton extends StatelessWidget {
  final Station station;

  const _WebsiteButton({required this.station});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(Icons.language, color: context.colors.textSecondary, size: 26),
      onPressed: () async {
        final String urlString = station.homepage.trim();
        if (urlString.isEmpty) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(context.l10n.noWebsite),
                backgroundColor: context.colors.surfaceLight,
              ),
            );
          }
          return;
        }

        final Uri? uri = Uri.tryParse(urlString);
        if (uri == null ||
            !uri.hasScheme ||
            (uri.scheme != 'http' && uri.scheme != 'https')) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(context.l10n.invalidWebsite),
                backgroundColor: context.colors.surfaceLight,
              ),
            );
          }
          return;
        }

        try {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(context.l10n.couldNotOpen(urlString)),
                backgroundColor: Colors.redAccent,
              ),
            );
          }
        }
      },
    );
  }
}
