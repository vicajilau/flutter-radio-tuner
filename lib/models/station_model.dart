import 'json.dart';

/// Data model representing a radio station.
/// Contains metadata such as the unique identifier (UUID), name, streaming URL,
/// favicon, genre tags, country, audio codec, and popularity statistics.
class Station {
  Station({
    required this.stationuuid,
    required this.name,
    required this.url,
    required this.urlResolved,
    required this.homepage,
    required this.favicon,
    required this.tags,
    required this.country,
    required this.countrycode,
    required this.state,
    required this.language,
    required this.codec,
    required this.bitrate,
    required this.votes,
    required this.clickcount,
  });

  factory Station.fromJson(JsonMap json) {
    String text(String key, [String fallback = '']) =>
        json[key] as String? ?? fallback;
    int number(String key) => switch (json[key]) {
      final int value => value,
      final value => int.tryParse('${value ?? ''}') ?? 0,
    };

    return Station(
      stationuuid: text('stationuuid'),
      name: text('name', 'Unknown Station'),
      url: text('url'),
      urlResolved: text('url_resolved', text('url')),
      homepage: text('homepage'),
      favicon: text('favicon'),
      tags: text('tags'),
      country: text('country'),
      countrycode: text('countrycode'),
      state: text('state'),
      language: text('language'),
      codec: text('codec', 'MP3'),
      bitrate: number('bitrate'),
      votes: number('votes'),
      clickcount: number('clickcount'),
    );
  }

  final String stationuuid;
  final String name;
  final String url;
  final String urlResolved;
  final String homepage;
  final String favicon;
  final String tags;
  final String country;
  final String countrycode;
  final String state;
  final String language;
  final String codec;
  final int bitrate;
  final int votes;
  final int clickcount;

  /// The [homepage] as an address a browser can open. Null if the station has
  /// none, or what it gives is not a web address.
  Uri? get webPage {
    final uri = Uri.tryParse(homepage.trim());
    return uri != null && (uri.isScheme('http') || uri.isScheme('https'))
        ? uri
        : null;
  }

  /// Parse the comma-separated list of tags into a list of clean strings.
  List<String> get tagList {
    if (tags.isEmpty) return [];
    return tags
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
  }

  JsonMap toJson() {
    return {
      'stationuuid': stationuuid,
      'name': name,
      'url': url,
      'url_resolved': urlResolved,
      'homepage': homepage,
      'favicon': favicon,
      'tags': tags,
      'country': country,
      'countrycode': countrycode,
      'state': state,
      'language': language,
      'codec': codec,
      'bitrate': bitrate,
      'votes': votes,
      'clickcount': clickcount,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Station && other.stationuuid == stationuuid;
  }

  @override
  int get hashCode => stationuuid.hashCode;
}
