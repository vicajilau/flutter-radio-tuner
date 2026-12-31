import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/extensions/context_l10n.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/browser_provider.dart';
import 'favorites_deck.dart';
import 'history_tile.dart';

/// The user's own stations: favorites and recently played ones.
///
/// Hidden while searching or filtering, so that the results are on screen.
class LibrarySections extends ConsumerWidget {
  const LibrarySections({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(browserProvider.select((s) => s.isFiltering))) {
      return const SizedBox.shrink();
    }
    final history = ref.watch(browserProvider.select((s) => s.historyStations));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FavoritesDeck(),
        if (history.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
            child: Text(
              context.l10n.recentlyPlayed,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: context.colors.textPrimary,
              ),
            ),
          ),
          SizedBox(
            height: 90,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: history.length,
              itemBuilder: (context, index) =>
                  HistoryTile(station: history[index]),
            ),
          ),
        ],
      ],
    );
  }
}
