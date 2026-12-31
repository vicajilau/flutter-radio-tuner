import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// The illustration of the village: by day in light theme, by night in dark.
class Landscape extends StatelessWidget {
  final Alignment alignment;

  /// Blends the lower part into the background of the screen.
  final bool fadeOut;

  const Landscape({
    super.key,
    this.alignment = Alignment.center,
    this.fadeOut = false,
  });

  /// How the header of the home screen frames the illustration.
  static const headerAlignment = Alignment(0, 0.36);

  static double headerHeight(BuildContext context) =>
      MediaQuery.paddingOf(context).top + 110;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = context.colors.background;

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          isDark ? 'assets/landscape_night.jpg' : 'assets/landscape.jpg',
          fit: BoxFit.cover,
          alignment: alignment,
          // Keeps the previous picture while the other one loads.
          gaplessPlayback: true,
        ),
        if (fadeOut)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.6, 1],
                colors: [background.withValues(alpha: 0), background],
              ),
            ),
          ),
      ],
    );
  }
}
