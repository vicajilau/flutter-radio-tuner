import 'package:flutter_test/flutter_test.dart';
import 'package:las_fuesas/models/country.dart';
import 'package:las_fuesas/models/country_search.dart';
import 'package:las_fuesas/models/station_model.dart';

const _spain = Country(name: 'Spain', code: 'ES');
const _peru = Country(name: 'Peru', code: 'PE');

List<String> _search(String query, {String? ownCode}) => [
  for (final country in searchCountries(
    [_spain, _peru],
    query: query,
    ownCode: ownCode,
    nameOf: (c) => c == _spain ? 'España' : 'Perú',
  ))
    country.code,
];

Uri? _webPage(String homepage) =>
    Station.fromJson({'homepage': homepage}).webPage;

void main() {
  test('finds countries by either name, without minding accents', () {
    expect(_search('peru'), ['PE']);
    expect(_search(' ESPAN'), ['ES']);
    expect(_search('spain'), ['ES']);
  });

  test('lists the own country first', () {
    expect(_search('', ownCode: 'PE'), ['PE', 'ES']);
  });

  test('accepts only web addresses as the page of a station', () {
    expect(_webPage(' https://radio.test ')?.host, 'radio.test');
    expect(_webPage(''), isNull);
    expect(_webPage('radio.test'), isNull);
    expect(_webPage('ftp://radio.test'), isNull);
  });
}
