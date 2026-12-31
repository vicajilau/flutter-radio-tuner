import '../models/night_sound.dart';

/// What is heard on the night screen.
class NightState {
  const NightState({
    this.sounds = const {},
    this.isPaused = false,
    this.secondsLeft = 0,
    this.volumes = const {},
  });

  /// The sounds turned on.
  final Set<NightSound> sounds;

  /// True while they are paused from outside the screen.
  final bool isPaused;

  /// Seconds until they all stop, or 0 if no countdown is running.
  final int secondsLeft;

  /// Volume of each sound that is not at full, from 0 to 1.
  final Map<NightSound, double> volumes;

  double volumeOf(NightSound sound) => volumes[sound] ?? 1;

  bool get isSounding => sounds.isNotEmpty && !isPaused;

  NightState copyWith({
    Set<NightSound>? sounds,
    bool? isPaused,
    int? secondsLeft,
    Map<NightSound, double>? volumes,
  }) => NightState(
    sounds: sounds ?? this.sounds,
    isPaused: isPaused ?? this.isPaused,
    secondsLeft: secondsLeft ?? this.secondsLeft,
    volumes: volumes ?? this.volumes,
  );
}
