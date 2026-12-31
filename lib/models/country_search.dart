import 'country.dart';

/// The [countries] whose name contains [query], ignoring case and accents. The
/// one with [ownCode] comes first.
///
/// Both the name of the directory and the one shown by [nameOf] are searched.
List<Country> searchCountries(
  List<Country> countries, {
  required String query,
  required String Function(Country) nameOf,
  String? ownCode,
}) {
  final wanted = _plain(query.trim());
  final matching = countries.where(
    (country) =>
        _plain(country.name).contains(wanted) ||
        _plain(nameOf(country)).contains(wanted),
  );

  return [
    ...matching.where((country) => country.code == ownCode),
    ...matching.where((country) => country.code != ownCode),
  ];
}

String _plain(String text) {
  const accented = 'áéíóúüñ';
  const unaccented = 'aeiouun';
  var plain = text.toLowerCase();
  for (var i = 0; i < accented.length; i++) {
    plain = plain.replaceAll(accented[i], unaccented[i]);
  }
  return plain;
}
