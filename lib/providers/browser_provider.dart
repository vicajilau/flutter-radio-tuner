import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/default_tags.dart';
import '../core/di/di_providers.dart';
import '../core/repositories/station_repository.dart';
import '../core/services/settings_service.dart';
import '../models/country.dart';
import '../models/station_model.dart';
import 'browser_state.dart';

export 'browser_state.dart';

part 'browser_provider.g.dart';

/// ============================================================================
/// BROWSER PROVIDER
/// ============================================================================
///
/// This provider is responsible exclusively for searching, browsing, caching,
/// and displaying radio stations from the repository (Single Responsibility Principle).
///
/// **Key Responsibilities:**
/// 1. Queries the [StationRepository] for popular stations, searches and category tags.
/// 2. Manages search queries and tag filtering logic in the exploration section.
/// 3. Exposes state flags such as initialization status, active loadings, or API error messages.
///
/// **Decoupling Rationale:**
/// Keeps all search query state, text changes, loading flags, and lists isolated.
/// This prevents keystroke debounces or country category filter changes in the UI
/// from triggering rebuilds of the active audio player screen or player controls.
/// ============================================================================

/// Notifier managing station searches, category listing and caching.
@Riverpod(keepAlive: true)
class Browser extends _$Browser {
  late final StationRepository _repository;
  late final SettingsService _settings;

  /// Identifies the latest search, so that late responses from older ones are
  /// discarded.
  int _latestSearch = 0;

  /// Stations the server has given for the list shown, repeated ones included,
  /// which is where the next page starts.
  int _received = 0;

  @override
  BrowserState build() {
    // Resolve the station repository singleton via Riverpod DI
    _repository = ref.watch(stationRepositoryProvider);
    _settings = ref.watch(settingsServiceProvider);

    // Defer initial data load so it runs after the provider is fully built
    Future.microtask(_initData);

    return BrowserState(country: _settings.getSelectedCountry());
  }

  /// Initial setup fetching popular stations, tags, and local history.
  Future<void> _initData() async {
    // 1. Try to load cached data from Hive (even if expired) for instant UI response
    try {
      final cachedPopular = await _repository.getCachedPopularStations();
      final cachedTags = await _repository.getCachedPopularTags();

      if (cachedPopular.isNotEmpty || cachedTags.isNotEmpty) {
        // Render cached data immediately so user sees it instantly!
        if (!state.isFiltering && state.country == null) {
          _received = cachedPopular.length;
        }
        state = state.copyWith(
          popularStations: cachedPopular,
          nextPage: state.isFiltering || state.country != null
              ? null
              : _after(cachedPopular, popularPageSize),
          tags: cachedTags.isNotEmpty ? cachedTags : defaultTags,
          // What was searched meanwhile stays.
          stations: state.isFiltering
              ? null
              : (state.country == null ? List.of(cachedPopular) : []),
          isInitialized: true,
          // Mark that we are still updating in background
          isLoadingData: state.isFiltering ? null : true,
        );
      }
    } catch (e) {
      debugPrint('Error loading initial offline cache: $e');
    }

    // 2. Fetch fresh data from network in background
    try {
      // Find out which API servers are active.
      await _repository.initialize();

      // The API service answers from its cache while it is fresh.
      final popular = await _repository.getPopularStations();

      // Fetch popular tags (with static fallback in case of server failure)
      var tagsList = <String>[];
      try {
        tagsList = await _repository.getPopularTags();
      } catch (e) {
        debugPrint('Error fetching tags: $e');
        tagsList = state.tags.isNotEmpty ? state.tags : defaultTags;
      }

      // A search made meanwhile has its own results, and tells by itself
      // whether it is still loading.
      final isSearching = state.isFiltering;
      final hasCountry = state.country != null;
      if (!isSearching && !hasCountry) _received = popular.length;
      state = state.copyWith(
        nextPage: isSearching || hasCountry
            ? null
            : _after(popular, popularPageSize),
        popularStations: popular,
        tags: tagsList,
        stations: isSearching || hasCountry ? null : List.of(popular),
        isInitialized: true,
        isLoadingData: isSearching ? null : false,
        // Clear any previous error
        error: isSearching ? null : () => null,
      );
      if (!isSearching && hasCountry) await search();
    } catch (e) {
      debugPrint('Initialization error: $e');
      // If we don't even have cached data, show error
      if (state.popularStations.isEmpty) {
        state = state.copyWith(
          error: () => BrowserError.loadFailed,
          stations: [],
          isLoadingData: false,
        );
      } else {
        // If we have cached data, just stop loading and don't fail hard
        state = state.copyWith(isLoadingData: false);
      }
    }
  }

  /// Retry initialization if the startup API query fails.
  Future<void> retryInitialization() async {
    await _initData();
  }

  /// Reloads fresh data from the network (bypassing caches), but preserves current playback.
  Future<void> refreshData() async {
    state = state.copyWith(isLoadingData: true);
    try {
      // 1. Re-initialize the repository (resolves a fresh active API server)
      await _repository.initialize();

      // 2. Fetch fresh popular stations and tags with forceRefresh = true
      final popular = await _repository.getPopularStations(forceRefresh: true);

      var tagsList = <String>[];
      try {
        tagsList = await _repository.getPopularTags(forceRefresh: true);
      } catch (e) {
        debugPrint('Error refreshing tags: $e');
        tagsList = state.tags;
      }

      _received = popular.length;
      state = state.copyWith(
        nextPage: _after(popular, popularPageSize),
        popularStations: popular,
        tags: tagsList,
        stations: List.of(popular),
        isInitialized: true,
        isLoadingData: false,
        error: () => null,
      );
      if (state.country != null || state.isFiltering) await search();
    } catch (e) {
      debugPrint('Error refreshing data from network: $e');
      state = state.copyWith(
        isLoadingData: false,
        error: () => BrowserError.refreshFailed,
      );
    }
  }

  /// Search and filter stations using query and/or selected tag.
  ///
  /// Updates search filters in the state and performs repository queries.
  /// If filters are completely empty, falls back to the popular stations list.
  Future<void> search({String? query, String? tag}) async {
    final search = ++_latestSearch;
    state = state.copyWith(
      isLoadingData: true,
      error: () => null,
      nextPage: NextPage.none,
    );

    var currentQuery = state.searchQuery;
    var currentTag = state.selectedTag;

    if (query != null) {
      currentQuery = query;
    }
    if (tag != null) {
      // Toggle logic: if tag is already selected, deselect it. Otherwise select it.
      if (currentTag == tag) {
        currentTag = '';
      } else {
        currentTag = tag;
      }
    }

    state = state.copyWith(searchQuery: currentQuery, selectedTag: currentTag);

    try {
      final isPopular =
          currentQuery.isEmpty && currentTag.isEmpty && state.country == null;
      final results = isPopular
          ? List.of(state.popularStations)
          : await _fetch();
      if (search != _latestSearch) return;
      _received = results.length;
      state = state.copyWith(
        stations: results,
        isLoadingData: false,
        nextPage: _after(results, isPopular ? popularPageSize : searchPageSize),
      );
    } catch (e) {
      debugPrint('Search error: $e');
      if (search != _latestSearch) return;
      state = state.copyWith(
        error: () => BrowserError.searchFailed,
        stations: [],
        isLoadingData: false,
        nextPage: NextPage.none,
      );
    }
  }

  /// Adds the next stations to the end of the list, if there are more and they
  /// are not on their way already.
  Future<void> loadMore() async {
    if (state.nextPage case NextPage.none || NextPage.loading) return;
    final search = _latestSearch;
    final shown = state.stations;
    // The list may be replaced while waiting, which makes the answer useless.
    bool isOutdated() =>
        search != _latestSearch || !identical(shown, state.stations);

    state = state.copyWith(nextPage: NextPage.loading);
    try {
      final known = {for (final station in shown) station.stationuuid};
      var added = <Station>[];
      var next = NextPage.ready;
      // A page may bring nothing but stations already shown, as the ranking
      // moves between requests.
      while (added.isEmpty && next == NextPage.ready) {
        final page = await _fetch(offset: _received);
        if (isOutdated()) return;
        _received += page.length;
        added = [
          for (final station in page)
            if (known.add(station.stationuuid)) station,
        ];
        next = _after(page, searchPageSize);
      }
      state = state.copyWith(stations: [...shown, ...added], nextPage: next);
    } catch (e) {
      debugPrint('Error loading more stations: $e');
      if (isOutdated()) return;
      state = state.copyWith(nextPage: NextPage.failed);
    }
  }

  /// Stations that match the filters, from [offset] on.
  Future<List<Station>> _fetch({int offset = 0}) => _repository.searchStations(
    query: state.searchQuery.isNotEmpty ? state.searchQuery : null,
    tag: state.selectedTag.isNotEmpty ? state.selectedTag : null,
    countryCode: state.country?.code,
    offset: offset,
  );

  /// A page that is not full is the last one.
  static NextPage _after(List<Station> page, int pageSize) =>
      page.length < pageSize ? NextPage.none : NextPage.ready;

  /// Shows stations of [country] only, or from anywhere if null. The choice is
  /// remembered.
  Future<void> selectCountry(Country? country) async {
    state = state.copyWith(country: () => country);
    await _settings.saveSelectedCountry(country);
    await search();
  }

  /// Clears the search and the genre filter. The country stays.
  Future<void> clearFilters() async {
    state = state.copyWith(searchQuery: '', selectedTag: '');
    await search();
  }
}
