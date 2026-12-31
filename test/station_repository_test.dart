import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/core/repositories/station_repository.dart';
import 'package:las_fuesas/core/services/api_service.dart';
import 'package:las_fuesas/models/country.dart';

class _Api extends Fake implements ApiService {
  @override
  Future<List<Country>> getTopCountries({int limit = 15}) async => const [
    Country(name: 'Spain', code: 'ES'),
    Country(name: 'Nowhere', code: ''),
    Country(name: 'Wrong', code: 'ABC'),
  ];
}

void main() {
  test('offers only the countries with a valid code', () async {
    final repository = StationRepositoryImpl(_Api());

    expect((await repository.getCountries()).map((c) => c.code), ['ES']);
  });
}
