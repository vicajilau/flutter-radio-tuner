import 'package:material_ui/material_ui.dart';

/// The illustration the app is drawn around, and the colors taken from it.
/// By day in light theme, by night in dark.
abstract final class Illustration {
  /// The whole scene, with the radio tower.
  static String splash(BuildContext context) =>
      _isDark(context) ? 'assets/splash_night.jpg' : 'assets/splash.jpg';

  /// The village on its own.
  static String landscape(BuildContext context) =>
      _isDark(context) ? 'assets/landscape_night.jpg' : 'assets/landscape.jpg';

  /// The color of the sky at the top of each picture. The native launch
  /// screens use it too.
  static Color sky(BuildContext context) =>
      _isDark(context) ? const Color(0xFF080E20) : const Color(0xFF47ACE2);

  /// The outline of the drawings.
  static const ink = Color(0xFF17406B);

  /// The light of the windows.
  static const amber = Color(0xFFF9B233);

  static bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;
}
