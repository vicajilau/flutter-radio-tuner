import 'package:flutter/foundation.dart';
import 'package:flutter_volume_controller/flutter_volume_controller.dart';

/// The media volume of the device.
class SystemVolume {
  /// Reports the current volume and every later change to [onChanged]. The
  /// volume bar of the system is hidden, as the app has its own slider.
  Future<void> follow(ValueChanged<double> onChanged) async {
    try {
      await FlutterVolumeController.updateShowSystemUI(false);
      final current = await FlutterVolumeController.getVolume();
      if (current != null) onChanged(current);
      FlutterVolumeController.addListener(onChanged);
    } catch (e) {
      debugPrint('Failed to initialize volume controller: $e');
    }
  }

  Future<void> set(double volume) async {
    try {
      await FlutterVolumeController.setVolume(volume);
    } catch (e) {
      debugPrint('Failed to set system volume: $e');
    }
  }

  void stopFollowing() => FlutterVolumeController.removeListener();
}
