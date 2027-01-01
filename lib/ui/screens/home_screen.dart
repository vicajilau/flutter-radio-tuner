import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/browser_provider.dart';
import '../widgets/common/app_annotated_region.dart';
import '../widgets/common/landscape.dart';
import '../widgets/home/browser_error_banner.dart';
import '../widgets/home/explore_stations.dart';
import '../widgets/home/genre_selector.dart';
import '../widgets/home/header_animals.dart';
import '../widgets/home/info_button.dart';
import '../widgets/home/mini_player.dart';
import '../widgets/home/night_entrance.dart';
import '../widgets/home/station_search_bar.dart';
import '../widgets/home/status_bar_scrim.dart';
import '../widgets/home/stretchy_header.dart';
import '../widgets/library/library_sections.dart';

/// Main landing screen of the application containing the dashboard,
/// search bar, popular genres, recently played list, and stations list.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.showHeader = true});

  /// False while the loading illustration is still on its way to the header.
  final bool showHeader;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

/// State management for [HomeScreen] that holds the search text, which other sections can reset.
class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetSearch() {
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
            RefreshIndicator(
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
                  StretchyHeader(
                    height: Landscape.headerHeight(context),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        NightEntrance(
                          isShown: widget.showHeader,
                          children: [
                            Visibility.maintain(
                              visible: widget.showHeader,
                              child: const Landscape(
                                alignment: Landscape.headerAlignment,
                                fadeOut: true,
                              ),
                            ),
                            // They show up once the picture has arrived.
                            AnimatedOpacity(
                              opacity: widget.showHeader ? 1 : 0,
                              duration: const Duration(milliseconds: 500),
                              child: const HeaderAnimals(),
                            ),
                          ],
                        ),
                        if (widget.showHeader)
                          Positioned(
                            // Its room to be tapped puts it level with
                            // the moon.
                            top: MediaQuery.paddingOf(context).top,
                            left: MediaQuery.paddingOf(context).left + 4,
                            child: const InfoButton(),
                          ),
                      ],
                    ),
                  ),

                  // The picture above goes from side to side; the rest keeps
                  // clear of the camera and the buttons of the system.
                  SliverSafeArea(
                    top: false,
                    bottom: false,
                    sliver: SliverMainAxisGroup(
                      slivers: [
                        SliverToBoxAdapter(
                          child: StationSearchBar(
                            controller: _searchController,
                            onReset: _resetSearch,
                          ),
                        ),

                        // Category Tabs (Tags)
                        const SliverToBoxAdapter(child: GenreSelector()),

                        // Favorites and recently played
                        const SliverToBoxAdapter(child: LibrarySections()),

                        const SliverToBoxAdapter(child: BrowserErrorBanner()),

                        // Explore Section Title
                        ExploreSectionTitle(onReset: _resetSearch),

                        // Explore Station List (rebuilds granularly on search query/results change)
                        ExploreStationsList(onReset: _resetSearch),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: StatusBarScrim.height(context),
              child: const StatusBarScrim(),
            ),

            // Bottom Floating Mini Player
            const Positioned(bottom: 0, left: 0, right: 0, child: MiniPlayer()),
          ],
        ),
      ),
    );
  }
}
