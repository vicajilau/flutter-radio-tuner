import 'package:material_ui/material_ui.dart';

import '../../../core/extensions/context_l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../surface_card.dart';

/// Top of the player: the button that closes it and the live label.
class PlayerHeader extends StatelessWidget {
  const PlayerHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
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
