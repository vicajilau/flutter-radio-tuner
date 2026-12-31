import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../providers/browser_provider.dart';
import '../../../providers/history_provider.dart';
import '../../extensions/context_l10n.dart';
import '../common/section_header.dart';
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
    final history = ref.watch(historyProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FavoritesDeck(),
        if (history.isNotEmpty) ...[
          SectionHeader(context.l10n.recentlyPlayed),
          SizedBox(
            height: MediaQuery.textScalerOf(context).scale(13) * 1.5 + 26,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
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
