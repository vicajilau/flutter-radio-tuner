import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/extensions/context_l10n.dart';
import '../../providers/browser_provider.dart';
import 'clear_history_button.dart';
import 'favorites_deck.dart';
import 'history_tile.dart';
import 'section_header.dart';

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
          SectionHeader(
            context.l10n.recentlyPlayed,
            action: const ClearHistoryButton(),
          ),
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
