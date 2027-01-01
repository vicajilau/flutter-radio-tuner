// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get searchPlaceholder => 'Search stations';

  @override
  String get favoriteStations => 'Favorites';

  @override
  String get recentlyPlayed => 'Recent';

  @override
  String get recommendedStations => 'Recommended';

  @override
  String get searchResults => 'Search Results';

  @override
  String get selectGenreToExplore => 'Select a genre to start exploring';

  @override
  String get noFavoritesYet => 'No favorite stations yet';

  @override
  String get favoritesSubtitle => 'Your favorite stations will appear here';

  @override
  String get noRecentlyPlayed => 'No recently played stations';

  @override
  String get recentlyPlayedSubtitle =>
      'Stations you listen to will appear here';

  @override
  String get noRecommended => 'No recommended stations';

  @override
  String get recommendedSubtitle => 'Check back later for recommendations';

  @override
  String get nowStreaming => 'LIVE';

  @override
  String get noStationSelected => 'No station selected.';

  @override
  String sleepIn(String time) {
    return 'Sleep in $time';
  }

  @override
  String get noWebsite => 'No website available for this station.';

  @override
  String get invalidWebsite => 'Invalid station website URL.';

  @override
  String couldNotOpen(String url) {
    return 'Could not open: $url';
  }

  @override
  String get clearSearchAndFilters => 'Clear search and genre';

  @override
  String noStationsFoundForQuery(String query) {
    return 'No stations found matching \"$query\"';
  }

  @override
  String noStationsFoundForCategory(String tag) {
    return 'No stations found in category \"$tag\"';
  }

  @override
  String get noStationsFoundForFilters =>
      'No stations found matching the current filters';

  @override
  String get sleepTimer => 'SLEEP TIMER';

  @override
  String get sleepTimerSubtitle => 'Automatically stop playback after duration';

  @override
  String get cancel => 'Cancel';

  @override
  String get connecting => 'Connecting...';

  @override
  String get buffering => 'Buffering...';

  @override
  String get playingLive => 'Playing Live';

  @override
  String get paused => 'Paused';

  @override
  String get bufferingStream => 'Buffering stream...';

  @override
  String get resolvingNodes => 'Tuning in...';

  @override
  String get connectionError => 'Connection Error';

  @override
  String get loadFailed =>
      'Failed to load initial radio data. Please check your connection.';

  @override
  String get searchFailed => 'Search failed. Please try again.';

  @override
  String get refreshFailed => 'Failed to refresh. Showing cached data.';

  @override
  String get noStationsFound => 'No Stations Found';

  @override
  String get searchEmptySubtitle =>
      'Try searching for a different name, genre, or tag.';

  @override
  String get noStationsAvailable => 'No stations available right now.';

  @override
  String get retryConnection => 'Retry Connection';

  @override
  String get about => 'About';

  @override
  String get aboutPlace => 'A village in Soria, Spain';

  @override
  String get aboutStory =>
      'A village of stone houses, given to herding and livestock, where there is still no phone signal today. The family of the person who made this app were shepherds there, and this radio carries its name as a small tribute to them.';

  @override
  String get aboutWish =>
      'May it keep you company: by day with the radio, and by night with the sounds of the countryside.';

  @override
  String get loadingMoreStations => 'Loading more stations...';

  @override
  String get loadMoreFailed => 'Could not load more stations';

  @override
  String get retry => 'Retry';

  @override
  String get noMoreStations => 'There are no more stations';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get reset => 'Reset';

  @override
  String get noInternet => 'No internet connection';

  @override
  String get reconnecting => 'Reconnecting...';

  @override
  String get streamOffline =>
      'Unable to play this station. The stream may be offline.';

  @override
  String get wholeWorld => 'Worldwide';

  @override
  String get searchCountry => 'Search country';

  @override
  String get countriesUnavailable => 'Could not load the list of countries';

  @override
  String get searchWorldwide => 'Search worldwide';

  @override
  String get addToFavorites => 'Add to favorites';

  @override
  String get removeFromFavorites => 'Remove from favorites';

  @override
  String get removeFromRecent => 'Remove from recent';

  @override
  String get nightSounds => 'Night sounds';

  @override
  String get nightHint => 'Tap the scenery to listen';

  @override
  String get soundRain => 'Rain';

  @override
  String get soundCampfire => 'Campfire';

  @override
  String get soundStream => 'Stream';

  @override
  String get soundWind => 'Wind';

  @override
  String get soundFrogs => 'Frogs';

  @override
  String get soundCrickets => 'Crickets';

  @override
  String get soundLevels => 'Volume of each sound';

  @override
  String get soundThunder => 'Thunder';

  @override
  String get soundOwls => 'Owls';

  @override
  String get lastMix => 'Same as last time';

  @override
  String get saveMix => 'Save mix';

  @override
  String mixNumber(int number) {
    return 'Mix $number';
  }

  @override
  String get mixOptions => 'Mix options';

  @override
  String get renameMix => 'Rename';

  @override
  String get replaceMix => 'Save what is playing here';

  @override
  String get deleteMix => 'Delete';

  @override
  String get save => 'Save';
}
