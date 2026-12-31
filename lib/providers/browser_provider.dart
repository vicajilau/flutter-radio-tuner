import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/default_tags.dart';
import '../core/di/di_providers.dart';
import '../core/repositories/station_repository.dart';
import '../models/country.dart';
import '../models/station_model.dart';
import 'browser_state.dart';
import 'history_revision_provider.dart';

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
/// 1. Queries the [StationRepository] for popular stations, category tags, and countries.
/// 2. Manages search queries and tag filtering logic in the exploration section.
/// 3. Maintains the loaded list of historical stations locally logged.
/// 4. Exposes state flags such as initialization status, active loadings, or API error messages.
///
/// **Decoupling Rationale:**
/// Keeps all search query state, text changes, loading flags, and lists isolated.
/// This prevents keystroke debounces or country category filter changes in the UI
/// from triggering rebuilds of the active audio player screen or player controls.
/// ============================================================================

/// Notifier managing station searches, category listing, caching, and history lists.
@Riverpod(keepAlive: true)
class Browser extends _$Browser {
  late final StationRepository _repository;

  /// Identifies the latest search, so that late responses from older ones are
  /// discarded.
  int _latestSearch = 0;

  @override
  BrowserState build() {
    // Resolve the station repository singleton via Riverpod DI
    _repository = ref.watch(stationRepositoryProvider);

    ref.listen(historyRevisionProvider, (_, _) => loadHistory());

    // Defer initial data load so it runs after the provider is fully built
    Future.microtask(_initData);

    return BrowserState(country: _repository.getSelectedCountry());
  }

  /// Initial setup fetching popular stations, tags, and local history.
  Future<void> _initData() async {
    // 1. Try to load cached data from Hive (even if expired) for instant UI response
    try {
      final cachedPopular = await _repository.getCachedPopularStations();
      final cachedTags = await _repository.getCachedPopularTags();
      final history = await _repository.getHistory();

      if (cachedPopular.isNotEmpty || cachedTags.isNotEmpty) {
        // Render cached data immediately so user sees it instantly!
        state = state.copyWith(
          popularStations: cachedPopular,
          tags: cachedTags.isNotEmpty ? cachedTags : defaultTags,
          stations: state.country == null ? List.of(cachedPopular) : [],
          historyStations: history,
          isInitialized: true,
          isLoadingData: true, // Mark that we are still updating in background
        );
      } else {
        state = state.copyWith(historyStations: history);
      }
    } catch (e) {
      debugPrint('Error loading initial offline cache: $e');
    }

    // 2. Fetch fresh data from network in background
    try {
      // Connect to the API server and establish connectivity checks
      await _repository.initialize();

      // Fetch popular stations (will use Dio memory caching internally)
      final popular = await _repository.getPopularStations();

      // Fetch popular tags (with static fallback in case of server failure)
      var tagsList = <String>[];
      try {
        tagsList = await _repository.getPopularTags();
      } catch (e) {
        debugPrint('Error fetching tags: $e');
        tagsList = state.tags.isNotEmpty ? state.tags : defaultTags;
      }

      // Load local history log
      await loadHistory();

      state = state.copyWith(
        popularStations: popular,
        tags: tagsList,
        stations: List.of(popular),
        isInitialized: true,
        isLoadingData: false,
        error: () => null, // Clear any previous error
      );
      if (state.country != null) await search();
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

  /// Load recently played stations list from local disk.
  Future<void> loadHistory() async {
    try {
      final history = await _repository.getHistory();
      state = state.copyWith(historyStations: history);
    } catch (e) {
      debugPrint('Error fetching history: $e');
    }
  }

  /// Takes one station out of the recently played ones.
  Future<void> removeFromHistory(Station station) async {
    final history = [
      for (final s in state.historyStations)
        if (s.stationuuid != station.stationuuid) s,
    ];
    state = state.copyWith(historyStations: history);
    try {
      await _repository.saveHistory(history);
    } catch (e) {
      debugPrint('Error saving history: $e');
    }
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

      state = state.copyWith(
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
    state = state.copyWith(isLoadingData: true, error: () => null);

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
      var results = <Station>[];
      final country = state.country;
      if (currentQuery.isEmpty && currentTag.isEmpty && country == null) {
        results = List.of(state.popularStations);
      } else {
        results = await _repository.searchStations(
          query: currentQuery.isNotEmpty ? currentQuery : null,
          tag: currentTag.isNotEmpty ? currentTag : null,
          countryCode: country?.code,
        );
      }
      if (search != _latestSearch) return;
      state = state.copyWith(stations: results, isLoadingData: false);
    } catch (e) {
      debugPrint('Search error: $e');
      if (search != _latestSearch) return;
      state = state.copyWith(
        error: () => BrowserError.searchFailed,
        stations: [],
        isLoadingData: false,
      );
    }
  }

  /// Shows stations of [country] only, or from anywhere if null. The choice is
  /// remembered.
  Future<void> selectCountry(Country? country) async {
    state = state.copyWith(country: () => country);
    await _repository.saveSelectedCountry(country);
    await search();
  }

  /// Clears the search and the genre filter. The country stays.
  Future<void> clearFilters() async {
    state = state.copyWith(searchQuery: '', selectedTag: '');
    await search();
  }
}
