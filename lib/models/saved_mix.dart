import 'night_sound.dart';

/// A combination of sounds, each at its volume, and the time they play for,
/// kept to hear it again.
class SavedMix {
  const SavedMix({
    required this.number,
    required this.volumes,
    this.name = '',
    this.timer = Duration.zero,
  });

  /// Tells it apart, and names it while it has no name.
  final int number;

  final String name;

  /// The sounds in it, with their volume from 0 to 1.
  final Map<NightSound, double> volumes;

  /// Time until its sounds stop, zero for never.
  final Duration timer;

  Map<String, Object> toJson() => {
    'number': number,
    'name': name,
    'timer': timer.inSeconds,
    'volumes': {
      for (final MapEntry(key: sound, value: volume) in volumes.entries)
        sound.name: volume,
    },
  };

  /// Null if [json] is not a mix.
  static SavedMix? fromJson(Object? json) {
    if (json case {
      'number': final int number,
      'name': final String name,
      'volumes': final Map<String, Object?> volumes,
    }) {
      final seconds = switch (json) {
        {'timer': final int seconds} => seconds,
        _ => 0,
      };
      return SavedMix(
        number: number,
        name: name,
        // Missing in the mixes saved before they had one.
        timer: Duration(seconds: seconds),
        volumes: {
          for (final sound in NightSound.values)
            if (volumes[sound.name] case final num volume)
              sound: volume.toDouble(),
        },
      );
    }
    return null;
  }

  SavedMix copyWith({
    String? name,
    Map<NightSound, double>? volumes,
    Duration? timer,
  }) => SavedMix(
    number: number,
    name: name ?? this.name,
    volumes: volumes ?? this.volumes,
    timer: timer ?? this.timer,
  );
}
