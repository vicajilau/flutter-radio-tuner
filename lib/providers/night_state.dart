import '../models/night_sound.dart';
import '../models/saved_mix.dart';

/// What is heard on the night screen.
class NightState {
  const NightState({
    this.sounds = const {},
    this.isPaused = false,
    this.secondsLeft = 0,
    this.volumes = const {},
    this.lastMix = const {},
    this.timer = Duration.zero,
  });

  /// The sounds turned on.
  final Set<NightSound> sounds;

  /// True while they are paused from outside the screen.
  final bool isPaused;

  /// Seconds until they all stop, or 0 if no countdown is running.
  final int secondsLeft;

  /// Volume of each sound that is not at full, from 0 to 1.
  final Map<NightSound, double> volumes;

  /// The sounds that were last heard together, to bring them back at once.
  final Set<NightSound> lastMix;

  /// The chosen time until everything stops, zero for never.
  final Duration timer;

  /// Whether what is turned on is [mix], volumes and timer included.
  bool isPlayingMix(SavedMix mix) =>
      timer == mix.timer &&
      sounds.length == mix.volumes.length &&
      mix.volumes.entries.every(
        (entry) =>
            sounds.contains(entry.key) &&
            (volumeOf(entry.key) - entry.value).abs() < 0.01,
      );

  /// What is turned on, with the volume of each.
  Map<NightSound, double> get heard => {
    for (final sound in sounds) sound: volumeOf(sound),
  };

  double volumeOf(NightSound sound) => volumes[sound] ?? 1;

  bool get isSounding => sounds.isNotEmpty && !isPaused;

  NightState copyWith({
    Set<NightSound>? sounds,
    bool? isPaused,
    int? secondsLeft,
    Map<NightSound, double>? volumes,
    Set<NightSound>? lastMix,
    Duration? timer,
  }) => NightState(
    sounds: sounds ?? this.sounds,
    isPaused: isPaused ?? this.isPaused,
    secondsLeft: secondsLeft ?? this.secondsLeft,
    volumes: volumes ?? this.volumes,
    lastMix: lastMix ?? this.lastMix,
    timer: timer ?? this.timer,
  );
}
