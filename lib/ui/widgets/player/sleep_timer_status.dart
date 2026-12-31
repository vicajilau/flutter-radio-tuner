import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/extensions/context_l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/playback_provider.dart';

/// Time left before the sleep timer stops the radio, while it is running.
class SleepTimerStatus extends ConsumerWidget {
  const SleepTimerStatus({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final radioState = ref.watch(playbackProvider);
    if (!radioState.isSleepTimerActive) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.timer, color: context.colors.secondary, size: 16),
          const SizedBox(width: 6),
          Text(
            context.l10n.sleepIn(radioState.sleepTimeFormatted),
            style: TextStyle(
              color: context.colors.secondary,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: () => ref.read(playbackProvider.notifier).cancelSleepTimer(),
            child: Icon(
              Icons.cancel,
              color: context.colors.textPrimary.withValues(alpha: 0.3),
              size: 16,
            ),
          ),
        ],
      ),
    );
  }
}
