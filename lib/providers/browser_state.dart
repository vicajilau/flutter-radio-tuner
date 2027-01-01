import '../models/country.dart';
import '../models/station_model.dart';

/// Failures the browser can report. The UI provides the translated message.
enum BrowserError {
  /// The initial station data could not be loaded.
  loadFailed,

  /// The search request failed.
  searchFailed,

  /// Fresh data could not be fetched, so the cached one is still shown.
  refreshFailed,
}

/// What there is after the end of the list.
enum NextPage {
  /// Nothing else.
  none,

  /// More stations, not asked for yet.
  ready,

  /// They are on their way.
  loading,

  /// They could not be fetched, and wait to be asked for again.
  failed,
}

/// Immutable state containing loaded list data and active search filters.
class BrowserState {
  BrowserState({
    this.stations = const [],
    this.popularStations = const [],
    this.tags = const [],
    this.isInitialized = false,
    this.isLoadingData = false,
    this.selectedTag = '',
    this.searchQuery = '',
    this.country,
    this.error,
    this.nextPage = NextPage.none,
  });

  /// The current list of search results or recommended popular stations.
  final List<Station> stations;

  /// Cached list of top popular stations resolved at startup.
  final List<Station> popularStations;

  /// Loaded list of popular category tags (e.g. Pop, Rock, Jazz).
  final List<String> tags;

  /// True if the stations and tags have been loaded.
  final bool isInitialized;

  /// True if an active API query or filter is fetching data in the background.
  final bool isLoadingData;

  /// The active category tag filter. Empty string if no tag is selected.
  final String selectedTag;

  /// The active text search query. Empty string if no text is queried.
  final String searchQuery;

  /// The country filter. Null to show stations from anywhere.
  final Country? country;

  /// Failure of the last load, search or refresh. Null if it succeeded.
  final BrowserError? error;

  /// Whether there are more stations than the ones in [stations].
  final NextPage nextPage;

  /// True while a search or a genre filter is applied.
  bool get isFiltering => searchQuery.isNotEmpty || selectedTag.isNotEmpty;

  /// Create a copy of the state with modified fields.
  /// Nullable [error] utilizes a generator function `Value? Function()?`
  /// to support explicitly resetting the error back to null.
  BrowserState copyWith({
    List<Station>? stations,
    List<Station>? popularStations,
    List<String>? tags,
    bool? isInitialized,
    bool? isLoadingData,
    String? selectedTag,
    String? searchQuery,
    Country? Function()? country,
    BrowserError? Function()? error,
    NextPage? nextPage,
  }) {
    return BrowserState(
      stations: stations ?? this.stations,
      popularStations: popularStations ?? this.popularStations,
      tags: tags ?? this.tags,
      isInitialized: isInitialized ?? this.isInitialized,
      isLoadingData: isLoadingData ?? this.isLoadingData,
      selectedTag: selectedTag ?? this.selectedTag,
      searchQuery: searchQuery ?? this.searchQuery,
      country: country != null ? country() : this.country,
      error: error != null ? error() : this.error,
      nextPage: nextPage ?? this.nextPage,
    );
  }
}
