import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/playback_provider.dart';

/// Volume slider, with buttons to mute and to turn it up.
class VolumeControl extends ConsumerWidget {
  const VolumeControl({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final radioState = ref.watch(playbackProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              radioState.isMuted ? Icons.volume_off : Icons.volume_down,
              color: context.colors.textSecondary,
            ),
            onPressed: () => ref.read(playbackProvider.notifier).toggleMute(),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: context.colors.primary,
                inactiveTrackColor: context.colors.textPrimary.withValues(
                  alpha: 0.08,
                ),
                thumbColor: context.colors.primary,
                trackHeight: 5,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              ),
              child: Slider(
                value: radioState.volume,
                onChanged: (val) =>
                    ref.read(playbackProvider.notifier).setVolume(val),
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.volume_up, color: context.colors.textSecondary),
            onPressed: () => ref
                .read(playbackProvider.notifier)
                .setVolume(radioState.volume + 0.1),
          ),
        ],
      ),
    );
  }
}
