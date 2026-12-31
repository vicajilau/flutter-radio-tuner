import 'package:las_fuesas/core/services/system_volume.dart';

/// A device volume that starts at its maximum.
class FakeSystemVolume implements SystemVolume {
  double volume = 1.0;
  bool isBarShown = true;

  @override
  Future<void> follow(void Function(double volume) onChanged) async {
    isBarShown = false;
    onChanged(volume);
  }

  @override
  Future<void> showBar(bool isShown) async => isBarShown = isShown;

  @override
  Future<void> set(double volume) async => this.volume = volume;

  @override
  void stopFollowing() {}
}
