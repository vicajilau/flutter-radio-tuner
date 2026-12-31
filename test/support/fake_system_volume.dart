import 'package:las_fuesas/core/services/system_volume.dart';

/// A device volume that starts at its maximum.
class FakeSystemVolume implements SystemVolume {
  double volume = 1.0;

  @override
  Future<void> follow(void Function(double volume) onChanged) async =>
      onChanged(volume);

  @override
  Future<void> set(double volume) async => this.volume = volume;

  @override
  void stopFollowing() {}
}
