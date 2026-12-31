import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/browser_provider.dart';
import '../../extensions/browser_error_l10n.dart';
import '../../extensions/context_l10n.dart';

/// Tells that the stations on screen could not be updated. With no stations
/// to show, the list itself explains why.
class BrowserErrorBanner extends ConsumerWidget {
  const BrowserErrorBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(
      browserProvider.select((s) => (s.error, s.stations.isNotEmpty)),
    );
    final error = data.$1;
    final hasStations = data.$2;
    if (error == null || !hasStations) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.redAccent.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                error.message(context.l10n),
                style: TextStyle(
                  color: context.colors.textPrimary,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
