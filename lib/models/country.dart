/// A country that stations can be filtered by.
class Country {
  const Country({required this.name, required this.code});

  /// Name in English, as the station directory gives it.
  final String name;

  /// ISO 3166-1 alpha-2 code.
  final String code;

  /// The flag emoji, made of the two letters of the code.
  String get flag => code.length != 2
      ? ''
      : String.fromCharCodes(
          code.toUpperCase().codeUnits.map((letter) => 0x1F1E6 + letter - 0x41),
        );

  @override
  bool operator ==(Object other) => other is Country && other.code == code;

  @override
  int get hashCode => code.hashCode;
}
