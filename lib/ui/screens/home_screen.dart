import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/browser_provider.dart';
import '../../core/theme/app_theme.dart';
import '../extensions/context_l10n.dart';
import '../widgets/common/app_annotated_region.dart';
import '../widgets/common/surface_card.dart';
import '../widgets/home/mini_player.dart';
import '../widgets/library/library_sections.dart';
import '../widgets/common/landscape.dart';
import '../widgets/home/genre_selector.dart';
import '../widgets/home/explore_stations.dart';
import '../extensions/browser_error_l10n.dart';

/// Main landing screen of the application containing the dashboard,
/// search bar, popular genres, recently played list, and stations list.
class HomeScreen extends ConsumerStatefulWidget {
  /// False while the loading illustration is still on its way to the header.
  final bool showHeader;

  const HomeScreen({super.key, this.showHeader = true});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

/// State management for [HomeScreen] that handles focus, input controllers, and search debouncing.
class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _resetSearch() {
    _debounce?.cancel();
    _searchController.clear();
    ref.read(browserProvider.notifier).clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    return AppAnnotatedRegion(
      child: Scaffold(
        body: Stack(
          children: [
            // Main Layout
            SafeArea(
              // The illustration reaches the top, and the list runs under the
              // navigation bar instead of ending in a hard line.
              top: false,
              bottom: false,
              child: RefreshIndicator(
                onRefresh: () async {
                  await ref.read(browserProvider.notifier).refreshData();
                },
                color: context.colors.primary,
                backgroundColor: context.colors.surface,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                    // The village
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: Landscape.headerHeight(context),
                        child: Visibility.maintain(
                          visible: widget.showHeader,
                          child: const Landscape(
                            alignment: Landscape.headerAlignment,
                            fadeOut: true,
                          ),
                        ),
                      ),
                    ),

                    // Search Bar
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20.0,
                          vertical: 10.0,
                        ),
                        child: SurfaceCard(
                          borderRadius: BorderRadius.circular(23),
                          child: TextField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            onChanged: (val) {
                              _debounce?.cancel();
                              if (val.isEmpty) {
                                ref
                                    .read(browserProvider.notifier)
                                    .search(query: val);
                              } else {
                                _debounce = Timer(
                                  const Duration(milliseconds: 500),
                                  () => ref
                                      .read(browserProvider.notifier)
                                      .search(query: val),
                                );
                              }
                            },
                            style: TextStyle(color: context.colors.textPrimary),
                            decoration: InputDecoration(
                              hintText: context.l10n.searchPlaceholder,
                              hintStyle: TextStyle(
                                color: context.colors.textMuted,
                              ),
                              prefixIcon: Icon(
                                Icons.search,
                                color: context.colors.textSecondary,
                              ),
                              suffixIcon:
                                  ValueListenableBuilder<TextEditingValue>(
                                    valueListenable: _searchController,
                                    builder: (context, value, child) {
                                      return value.text.isNotEmpty
                                          ? IconButton(
                                              icon: Icon(
                                                Icons.clear,
                                                color: context
                                                    .colors
                                                    .textSecondary,
                                              ),
                                              onPressed: () {
                                                _resetSearch();
                                                _searchFocusNode.unfocus();
                                              },
                                            )
                                          : const SizedBox.shrink();
                                    },
                                  ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Category Tabs (Tags)
                    const SliverToBoxAdapter(child: GenreSelector()),

                    // Favorites and recently played
                    const SliverToBoxAdapter(child: LibrarySections()),

                    // Error Message banner
                    SliverToBoxAdapter(
                      child: Consumer(
                        builder: (context, ref, child) {
                          final data = ref.watch(
                            browserProvider.select(
                              (s) => (s.error, s.stations.isNotEmpty),
                            ),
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
                                border: Border.all(
                                  color: Colors.redAccent.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: Colors.redAccent,
                                  ),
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
                        },
                      ),
                    ),

                    // Explore Section Title
                    ExploreSectionTitle(onReset: _resetSearch),

                    // Explore Station List (rebuilds granularly on search query/results change)
                    ExploreStationsList(onReset: _resetSearch),
                  ],
                ),
              ),
            ),

            // Keeps the status bar readable over whatever scrolls below it.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: MediaQuery.paddingOf(context).top + 24,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      // Solid enough behind the clock and the icons.
                      stops: const [0, 0.6, 1],
                      colors: [
                        context.colors.background.withValues(alpha: 0.9),
                        context.colors.background.withValues(alpha: 0.7),
                        context.colors.background.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Bottom Floating Mini Player
            const Positioned(bottom: 0, left: 0, right: 0, child: MiniPlayer()),
          ],
        ),
      ),
    );
  }
}
