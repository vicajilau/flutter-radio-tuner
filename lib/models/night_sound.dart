/// A sound to fall asleep to. They can sound together.
enum NightSound {
  rain,
  campfire,
  stream,
  wind,
  frogs,
  crickets;

  /// A recording that can be repeated without a break.
  String get asset => 'assets/sounds/$name.m4a';
}
