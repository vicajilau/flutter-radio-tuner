import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/volume_provider.dart';

/// Volume slider, with buttons to mute and to turn it up.
class VolumeControl extends ConsumerWidget {
  const VolumeControl({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final volume = ref.watch(volumeProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              volume.isMuted ? Icons.volume_off : Icons.volume_down,
              color: context.colors.textSecondary,
            ),
            onPressed: () => ref.read(volumeProvider.notifier).toggleMute(),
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
                value: volume.level,
                onChanged: (val) => ref.read(volumeProvider.notifier).set(val),
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.volume_up, color: context.colors.textSecondary),
            onPressed: () =>
                ref.read(volumeProvider.notifier).set(volume.level + 0.1),
          ),
        ],
      ),
    );
  }
}
