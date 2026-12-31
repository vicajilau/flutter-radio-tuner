import 'package:las_fuesas/core/repositories/station_repository.dart';
import 'package:las_fuesas/models/country.dart';
import 'package:las_fuesas/models/station_model.dart';

/// A repository kept in memory. Tests fill in the lists they need, and override
/// the methods whose behaviour they care about.
class FakeRepository implements StationRepository {
  var favorites = <Station>[];
  var history = <Station>[];
  var popular = <Station>[];
  var tags = <String>[];
  var countries = <Country>[];
  Country? selectedCountry;

  @override
  Future<void> initialize() async {}

  @override
  Future<List<Station>> getPopularStations({bool forceRefresh = false}) async =>
      popular;

  @override
  Future<List<String>> getPopularTags({bool forceRefresh = false}) async =>
      tags;

  @override
  Future<List<Station>> getCachedPopularStations() async => [];

  @override
  Future<List<String>> getCachedPopularTags() async => [];

  @override
  Future<List<Station>> searchStations({
    String? query,
    String? tag,
    String? countryCode,
  }) async => popular;

  @override
  Future<List<Country>> getCountries() async => countries;

  @override
  Future<List<Station>> getFavorites() async => List.of(favorites);

  @override
  Future<void> addFavorite(Station station) async {
    if (!favorites.contains(station)) favorites.add(station);
  }

  @override
  Future<void> removeFavorite(String stationuuid) async =>
      favorites.removeWhere((s) => s.stationuuid == stationuuid);

  @override
  Future<void> saveFavorites(List<Station> stations) async =>
      favorites = List.of(stations);

  @override
  Future<List<Station>> getHistory() async => List.of(history);

  @override
  Future<void> addHistory(Station station) async {
    history.removeWhere((s) => s.stationuuid == station.stationuuid);
    history.insert(0, station);
  }

  @override
  Future<void> saveHistory(List<Station> stations) async =>
      history = List.of(stations);

  @override
  Country? getSelectedCountry() => selectedCountry;

  @override
  Future<void> saveSelectedCountry(Country? country) async =>
      selectedCountry = country;
}
