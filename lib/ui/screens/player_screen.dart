import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/station_model.dart';
import '../../providers/playback_provider.dart';
import '../../core/theme/app_theme.dart';
import '../extensions/context_l10n.dart';
import '../widgets/common/landscape.dart';
import '../widgets/common/app_annotated_region.dart';
import '../widgets/player/now_playing_titles.dart';
import '../widgets/player/visualizer.dart';
import '../widgets/player/playback_error_banner.dart';
import '../widgets/player/player_controls.dart';
import '../widgets/player/player_header.dart';
import '../widgets/player/sleep_timer_status.dart';
import '../widgets/player/station_artwork.dart';
import '../widgets/player/stream_details.dart';
import '../widgets/player/volume_control.dart';

/// Detailed audio player screen displaying album art/station favicon,
/// buffering loaders, real-time waveform visualizer, sleep timer trigger,
/// volume slider, and sharing capabilities.
class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final radioState = ref.watch(playbackProvider);

    final Station? station = radioState.currentStation;

    // Fallback if no station is playing (shouldn't normally be reachable)
    if (station == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.nowStreaming)),
        body: Center(child: Text(context.l10n.noStationSelected)),
      );
    }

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
                          const PlayerHeader(),
                          if (radioState.error case final error?)
                            PlaybackErrorBanner(error: error),
                          StationArtwork(station: station, size: artworkSize),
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
                                    StreamDetails(station: station),
                                    const Spacer(),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24.0,
                                      ),
                                      child: Visualizer(
                                        isPlaying: radioState.isPlaying,
                                        height: 80,
                                      ),
                                    ),
                                    const SleepTimerStatus(),
                                    const Spacer(),
                                    const VolumeControl(),
                                    const SizedBox(height: 16),
                                    PlayerControls(station: station),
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
}
