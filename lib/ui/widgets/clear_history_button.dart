import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/extensions/context_l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/browser_provider.dart';

/// Empties the recently played stations, after asking.
class ClearHistoryButton extends ConsumerWidget {
  const ClearHistoryButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TextButton(
      // As tall as the heading, so that the section does not move down.
      style: TextButton.styleFrom(
        foregroundColor: context.colors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        minimumSize: const Size(48, 28),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
      onPressed: () => _confirm(context, ref),
      child: Text(context.l10n.clear),
    );
  }

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final browser = ref.read(browserProvider.notifier);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.colors.surface,
        title: Text(context.l10n.clearRecentTitle),
        content: Text(context.l10n.clearRecentMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.clear),
          ),
        ],
      ),
    );
    if (confirmed == true) await browser.clearHistory();
  }
}
