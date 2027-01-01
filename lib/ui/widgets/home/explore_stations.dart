import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/browser_provider.dart';
import '../../extensions/browser_error_l10n.dart';
import '../../extensions/context_l10n.dart';
import 'next_page_footer.dart';
import 'station_shimmer.dart';
import 'station_tile.dart';

/// Renders the section title of the explore area.
/// Automatically adjusts between "Recommended Stations" and "Search Results"
/// depending on whether active filters or queries are present.
class ExploreSectionTitle extends StatelessWidget {
  const ExploreSectionTitle({super.key, required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Consumer(
        builder: (context, ref, child) {
          final data = ref.watch(
            browserProvider.select((s) => (s.selectedTag, s.searchQuery)),
          );
          final selectedTag = data.$1;
          final searchQuery = data.$2;
          final hasFilter = selectedTag.isNotEmpty || searchQuery.isNotEmpty;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Wraps instead of overflowing with long titles or large text.
                Expanded(
                  child: Text(
                    hasFilter
                        ? context.l10n.searchResults
                        : context.l10n.recommendedStations,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 17,
                      color: context.colors.textPrimary,
                    ),
                  ),
                ),
                if (hasFilter)
                  TextButton(
                    onPressed: onReset,
                    child: Text(
                      context.l10n.reset,
                      style: TextStyle(color: context.colors.primary),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Renders the explore stations list section as a sliver.
/// Listens selectively to `isLoadingData`, `stations`, `error`, `searchQuery` and `selectedTag`
/// so that it only rebuilds when search states actually change.
class ExploreStationsList extends ConsumerWidget {
  const ExploreStationsList({super.key, required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoadingData = ref.watch(
      browserProvider.select((p) => p.isLoadingData),
    );
    final stations = ref.watch(browserProvider.select((p) => p.stations));
    final error = ref.watch(browserProvider.select((p) => p.error));
    final searchQuery = ref.watch(browserProvider.select((p) => p.searchQuery));
    final selectedTag = ref.watch(browserProvider.select((p) => p.selectedTag));
    final hasCountry = ref.watch(
      browserProvider.select((p) => p.country != null),
    );

    if (isLoadingData) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.0),
          child: StationShimmer(),
        ),
      );
    } else if (stations.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 60.0),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  error != null
                      ? Icons.wifi_off_rounded
                      : Icons.search_off_rounded,
                  size: 56,
                  color: context.colors.textMuted,
                ),
                const SizedBox(height: 20),
                Text(
                  error != null
                      ? context.l10n.connectionError
                      : context.l10n.noStationsFound,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold, fontSize: 20),
                ),
                const SizedBox(height: 10),
                Text(
                  error?.message(context.l10n) ??
                      (searchQuery.isNotEmpty
                          ? context.l10n.searchEmptySubtitle
                          : context.l10n.noStationsAvailable),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: context.colors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 28),
                if (error != null)
                  _PrimaryButton(
                    icon: Icons.refresh_rounded,
                    label: context.l10n.retryConnection,
                    onTap: () => ref
                        .read(browserProvider.notifier)
                        .retryInitialization(),
                  )
                else ...[
                  // What is missing may just be outside the chosen country,
                  // so that is offered first.
                  if (hasCountry)
                    _PrimaryButton(
                      icon: Icons.public,
                      label: context.l10n.searchWorldwide,
                      onTap: () => ref
                          .read(browserProvider.notifier)
                          .selectCountry(null),
                    ),
                  if (searchQuery.isNotEmpty || selectedTag.isNotEmpty) ...[
                    if (hasCountry) const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: onReset,
                      icon: const Icon(Icons.clear_all_rounded, size: 18),
                      label: Text(context.l10n.clearSearchAndFilters),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      );
    } else {
      return SliverPadding(
        padding: EdgeInsets.fromLTRB(
          12,
          0,
          12,
          100 + MediaQuery.paddingOf(context).bottom,
        ), // Extra space for mini player
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => index < stations.length
                ? StationTile(station: stations[index])
                // New after each page, so that it asks again if still in sight.
                : NextPageFooter(key: ValueKey(stations.length)),
            childCount: stations.length + 1,
          ),
        ),
      );
    }
  }
}

/// The main action offered when there are no stations to show.
class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: context.colors.primary,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: context.colors.primary.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            // Wraps instead of overflowing with large text.
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
