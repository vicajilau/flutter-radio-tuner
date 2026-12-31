import '../../models/country.dart';
import '../../models/station_model.dart';
import '../services/api_service.dart';

/// Interface for the radio station repository.
/// Defines the data access contract for fetching popular stations,
/// searches, tags and countries.
abstract class StationRepository {
  Future<void> initialize();
  Future<List<Station>> getPopularStations({bool forceRefresh});
  Future<List<String>> getPopularTags({bool forceRefresh});
  Future<List<Station>> searchStations({
    String? query,
    String? tag,
    String? countryCode,
  });
  Future<List<Country>> getCountries();
  Future<List<Station>> getCachedPopularStations();
  Future<List<String>> getCachedPopularTags();
}

/// [StationRepository] on top of [ApiService].
class StationRepositoryImpl implements StationRepository {
  StationRepositoryImpl(this._apiService);

  final ApiService _apiService;

  @override
  Future<void> initialize() async {
    await _apiService.initialize();
  }

  @override
  Future<List<Station>> getPopularStations({bool forceRefresh = false}) async {
    return _apiService.getTopStations(limit: 20, forceRefresh: forceRefresh);
  }

  @override
  Future<List<String>> getPopularTags({bool forceRefresh = false}) async {
    return _apiService.getTopTags(limit: 15, forceRefresh: forceRefresh);
  }

  @override
  Future<List<Station>> searchStations({
    String? query,
    String? tag,
    String? countryCode,
  }) async {
    return _apiService.searchStations(
      name: query,
      tag: tag,
      countryCode: countryCode,
      limit: 60,
    );
  }

  @override
  Future<List<Country>> getCountries() async {
    // More than there are countries, to get them all.
    final countries = await _apiService.getTopCountries(limit: 300);
    return [
      for (final country in countries)
        if (country.code.length == 2) country,
    ];
  }

  @override
  Future<List<Station>> getCachedPopularStations() async {
    return _apiService.getCachedTopStations(limit: 20);
  }

  @override
  Future<List<String>> getCachedPopularTags() async {
    return _apiService.getCachedTopTags(limit: 15);
  }
}
