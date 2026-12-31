import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/station_model.dart';
import '../../providers/favorites_provider.dart';
import '../../providers/playback_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/extensions/context_l10n.dart';
import '../widgets/landscape.dart';
import '../widgets/app_annotated_region.dart';
import '../widgets/surface_card.dart';
import '../widgets/now_playing_titles.dart';
import '../widgets/visualizer.dart';
import '../widgets/sleep_timer_sheet.dart';

import 'package:url_launcher/url_launcher.dart';

/// Detailed audio player screen displaying album art/station favicon,
/// buffering loaders, real-time waveform visualizer, sleep timer trigger,
/// volume slider, and sharing capabilities.
class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final radioState = ref.watch(playbackProvider);
    final favoritesState = ref.watch(favoritesProvider);

    final Station? station = radioState.currentStation;

    // Fallback if no station is playing (shouldn't normally be reachable)
    if (station == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.nowStreaming)),
        body: Center(child: Text(context.l10n.noStationSelected)),
      );
    }

    final bool isPlaying = radioState.isPlaying;
    final bool isBuffering = radioState.isBuffering;
    final bool isFavorited = favoritesState.favorites.any(
      (s) => s.stationuuid == station.stationuuid,
    );

    // Bounded by both sides, so that the controls below stay on screen.
    final screen = MediaQuery.sizeOf(context);
    final artworkSize = math.min(
      math.min(screen.width * 0.56, screen.height * 0.26),
      240.0,
    );

    return AppAnnotatedRegion(
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final top = MediaQuery.paddingOf(context).top;
            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Stack(
                  fit: StackFit.passthrough,
                  children: [
                    // The village, down to a bit below the top of the panel.
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: top + 72 + artworkSize + 24 + 48,
                      child: const Landscape(alignment: Alignment.bottomCenter),
                    ),
                    IntrinsicHeight(
                      child: Column(
                        children: [
                          SizedBox(height: top),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                SurfaceCard(
                                  borderRadius: BorderRadius.circular(24),
                                  child: IconButton(
                                    icon: Icon(
                                      Icons.keyboard_arrow_down,
                                      color: context.colors.textPrimary,
                                    ),
                                    onPressed: () => Navigator.pop(context),
                                  ),
                                ),
                                const _LiveLabel(),
                                const SizedBox(width: 48),
                              ],
                            ),
                          ),
                          if (radioState.error != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20.0,
                                vertical: 8.0,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16.0,
                                  vertical: 12.0,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.redAccent.withValues(
                                    alpha: 0.15,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.redAccent.withValues(
                                      alpha: 0.3,
                                    ),
                                    width: 1.0,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.wifi_off_rounded,
                                      color: Colors.redAccent,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        radioState.error ==
                                                PlaybackError.noInternet
                                            ? context.l10n.noInternet
                                            : (radioState.error ==
                                                      PlaybackError
                                                          .streamOffline
                                                  ? context.l10n.streamOffline
                                                  : context
                                                        .l10n
                                                        .connectionError),
                                        textAlign: TextAlign.left,
                                        style: TextStyle(
                                          color: context.colors.textPrimary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          // Center Album Art / Wave Visualizer
                          Hero(
                            tag: 'logo_${station.stationuuid}',
                            child: Container(
                              width: artworkSize,
                              height: artworkSize,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(28),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.3),
                                    blurRadius: 36,
                                    offset: const Offset(0, 16),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(28),
                                child: ColoredBox(
                                  // Many station logos are transparent, and would be lost on the illustration.
                                  color: Colors.white,
                                  child: Image.network(
                                    station.favicon,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(
                                        color: context.colors.surfaceLight,
                                        child: Center(
                                          child: Icon(
                                            Icons.radio,
                                            size: 70,
                                            color: context.colors.textMuted,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),
                          Expanded(
                            child: Material(
                              color: context.colors.background,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(32),
                              ),
                              child: SafeArea(
                                top: false,
                                child: Column(
                                  children: [
                                    const SizedBox(height: 20),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 32.0,
                                      ),
                                      child: NowPlayingTitles(
                                        station: station,
                                        trackTitle:
                                            radioState.currentTrackTitle,
                                      ),
                                    ),

                                    const SizedBox(height: 16),

                                    // Codec & Quality Details
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        if (station.codec.isNotEmpty) ...[
                                          _buildBadge(
                                            context,
                                            station.codec.toUpperCase(),
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        if (station.bitrate > 0)
                                          _buildBadge(
                                            context,
                                            '${station.bitrate} kbps',
                                          ),
                                      ],
                                    ),

                                    const Spacer(),

                                    // Animated Fluid Visualizer
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24.0,
                                      ),
                                      child: Visualizer(
                                        isPlaying: isPlaying,
                                        height: 80,
                                      ),
                                    ),

                                    if (radioState.isSleepTimerActive)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 12.0,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.timer,
                                              color: context.colors.secondary,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              context.l10n.sleepIn(
                                                radioState.sleepTimeFormatted,
                                              ),
                                              style: TextStyle(
                                                color: context.colors.secondary,
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            GestureDetector(
                                              onTap: () => ref
                                                  .read(
                                                    playbackProvider.notifier,
                                                  )
                                                  .cancelSleepTimer(),
                                              child: Icon(
                                                Icons.cancel,
                                                color: context
                                                    .colors
                                                    .textPrimary
                                                    .withValues(alpha: 0.3),
                                                size: 16,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                    const Spacer(),

                                    // Volume slider section
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24.0,
                                      ),
                                      child: Row(
                                        children: [
                                          IconButton(
                                            icon: Icon(
                                              radioState.isMuted
                                                  ? Icons.volume_off
                                                  : Icons.volume_down,
                                              color:
                                                  context.colors.textSecondary,
                                            ),
                                            onPressed: () => ref
                                                .read(playbackProvider.notifier)
                                                .toggleMute(),
                                          ),
                                          Expanded(
                                            child: SliderTheme(
                                              data: SliderTheme.of(context).copyWith(
                                                activeTrackColor:
                                                    context.colors.primaryStart,
                                                inactiveTrackColor: context
                                                    .colors
                                                    .textPrimary
                                                    .withValues(alpha: 0.08),
                                                thumbColor:
                                                    context.colors.primaryStart,
                                                trackHeight: 5,
                                                thumbShape:
                                                    const RoundSliderThumbShape(
                                                      enabledThumbRadius: 9,
                                                    ),
                                                overlayShape:
                                                    const RoundSliderOverlayShape(
                                                      overlayRadius: 14,
                                                    ),
                                              ),
                                              child: Slider(
                                                value: radioState.volume,
                                                onChanged: (val) => ref
                                                    .read(
                                                      playbackProvider.notifier,
                                                    )
                                                    .setVolume(val),
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            icon: Icon(
                                              Icons.volume_up,
                                              color:
                                                  context.colors.textSecondary,
                                            ),
                                            onPressed: () => ref
                                                .read(playbackProvider.notifier)
                                                .setVolume(
                                                  radioState.volume + 0.1,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(height: 16),

                                    // Main Playback Controls
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20.0,
                                        vertical: 8.0,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          // 1. Share / Web Page
                                          IconButton(
                                            icon: Icon(
                                              Icons.language,
                                              color:
                                                  context.colors.textSecondary,
                                              size: 26,
                                            ),
                                            onPressed: () async {
                                              final String urlString = station
                                                  .homepage
                                                  .trim();
                                              if (urlString.isEmpty) {
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        context.l10n.noWebsite,
                                                      ),
                                                      backgroundColor: context
                                                          .colors
                                                          .surfaceLight,
                                                    ),
                                                  );
                                                }
                                                return;
                                              }

                                              final Uri? uri = Uri.tryParse(
                                                urlString,
                                              );
                                              if (uri == null ||
                                                  !uri.hasScheme ||
                                                  (uri.scheme != 'http' &&
                                                      uri.scheme != 'https')) {
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        context
                                                            .l10n
                                                            .invalidWebsite,
                                                      ),
                                                      backgroundColor: context
                                                          .colors
                                                          .surfaceLight,
                                                    ),
                                                  );
                                                }
                                                return;
                                              }

                                              try {
                                                await launchUrl(
                                                  uri,
                                                  mode: LaunchMode
                                                      .externalApplication,
                                                );
                                              } catch (e) {
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                        SnackBar(
                                                          content: Text(
                                                            context.l10n
                                                                .couldNotOpen(
                                                                  urlString,
                                                                ),
                                                          ),
                                                          backgroundColor:
                                                              Colors.redAccent,
                                                        ),
                                                      );
                                                }
                                              }
                                            },
                                          ),

                                          // 2. Stop Button
                                          IconButton(
                                            icon: Icon(
                                              Icons.stop_rounded,
                                              color:
                                                  context.colors.textSecondary,
                                              size: 32,
                                            ),
                                            onPressed: () {
                                              ref
                                                  .read(
                                                    playbackProvider.notifier,
                                                  )
                                                  .stopRadio();
                                              Navigator.pop(context);
                                            },
                                          ),

                                          // 3. Center Large Play/Pause Toggle
                                          GestureDetector(
                                            onTap: () => ref
                                                .read(playbackProvider.notifier)
                                                .togglePlay(),
                                            child: Container(
                                              width: 80,
                                              height: 80,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: context.colors.accent,
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: context.colors.accent
                                                        .withValues(
                                                          alpha: 0.35,
                                                        ),
                                                    blurRadius: 20,
                                                    offset: const Offset(0, 8),
                                                  ),
                                                ],
                                              ),
                                              child: isBuffering
                                                  ? const Center(
                                                      child: CircularProgressIndicator(
                                                        valueColor:
                                                            AlwaysStoppedAnimation<
                                                              Color
                                                            >(Colors.white),
                                                      ),
                                                    )
                                                  : Icon(
                                                      isPlaying
                                                          ? Icons.pause
                                                          : Icons.play_arrow,
                                                      color: Colors.white,
                                                      size: 40,
                                                    ),
                                            ),
                                          ),

                                          // 4. Favorite Toggle
                                          IconButton(
                                            icon: Icon(
                                              isFavorited
                                                  ? Icons.favorite
                                                  : Icons.favorite_border,
                                              color: isFavorited
                                                  ? Colors.redAccent
                                                  : context
                                                        .colors
                                                        .textSecondary,
                                              size: 28,
                                            ),
                                            onPressed: () => ref
                                                .read(
                                                  favoritesProvider.notifier,
                                                )
                                                .toggleFavorite(station),
                                          ),

                                          // 5. Sleep Timer Button
                                          IconButton(
                                            icon: Icon(
                                              radioState.isSleepTimerActive
                                                  ? Icons.alarm_on
                                                  : Icons.alarm_add_outlined,
                                              color:
                                                  radioState.isSleepTimerActive
                                                  ? context.colors.secondary
                                                  : context
                                                        .colors
                                                        .textSecondary,
                                              size: 26,
                                            ),
                                            onPressed: () {
                                              showModalBottomSheet(
                                                context: context,
                                                backgroundColor:
                                                    Colors.transparent,
                                                builder: (context) =>
                                                    const SleepTimerSheet(),
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(height: 16),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBadge(BuildContext context, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: context.colors.surfaceLight,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: context.colors.textSecondary,
        ),
      ),
    );
  }
}

/// Pill telling that the station is live.
class _LiveLabel extends StatelessWidget {
  const _LiveLabel();

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: SurfaceCard(
        borderRadius: BorderRadius.circular(20),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.circle, size: 9, color: Colors.redAccent),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                context.l10n.nowStreaming,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  letterSpacing: 1,
                  color: context.colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
