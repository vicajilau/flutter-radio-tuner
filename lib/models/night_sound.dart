/// A sound to fall asleep to. They can sound together.
enum NightSound {
  rain(gain: 0.56),
  thunder,
  campfire,
  stream,
  wind(gain: 0.5),
  frogs(gain: 0.63),
  crickets(gain: 0.75),
  owls;

  const NightSound({this.gain = 1});

  /// What its recording is turned down by, so that all of them sound about as
  /// loud at full volume.
  final double gain;

  /// A recording that can be repeated without a break.
  String get asset => 'assets/sounds/$name.m4a';
}
