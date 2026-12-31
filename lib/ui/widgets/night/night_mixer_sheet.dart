import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/night_provider.dart';
import '../../extensions/context_l10n.dart';
import '../common/sheet_handle.dart';
import '../common/surface_card.dart';

/// Bottom sheet with the volume of each sound that is turned on.
class NightMixerSheet extends ConsumerWidget {
  const NightMixerSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final night = ref.watch(nightProvider);
    final notifier = ref.read(nightProvider.notifier);
    final l10n = context.l10n;

    return SurfaceCard(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      // All of them do not fit on a small phone.
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            const SizedBox(height: 16),
            // Always in the same order, whichever was turned on first.
            for (final sound in NightSound.values.where(night.sounds.contains))
              Row(
                children: [
                  SizedBox(
                    width: 80,
                    child: Text(switch (sound) {
                      NightSound.rain => l10n.soundRain,
                      NightSound.thunder => l10n.soundThunder,
                      NightSound.campfire => l10n.soundCampfire,
                      NightSound.stream => l10n.soundStream,
                      NightSound.wind => l10n.soundWind,
                      NightSound.frogs => l10n.soundFrogs,
                      NightSound.crickets => l10n.soundCrickets,
                      NightSound.owls => l10n.soundOwls,
                    }, style: TextStyle(color: context.colors.textPrimary)),
                  ),
                  Expanded(
                    child: Slider(
                      value: night.volumeOf(sound),
                      activeColor: context.colors.primary,
                      onChanged: (volume) => notifier.setVolume(sound, volume),
                      onChangeEnd: (_) => notifier.saveVolume(sound),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
