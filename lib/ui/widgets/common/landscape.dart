import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/illustration.dart';

/// The illustration of the village: by day in light theme, by night in dark.
class Landscape extends StatelessWidget {
  const Landscape({
    super.key,
    this.alignment = Alignment.center,
    this.fadeOut = false,
  });

  final Alignment alignment;

  /// Blends the lower part into the background of the screen.
  final bool fadeOut;

  /// How the header of the home screen frames the illustration. At 0.8 the
  /// lowest rock of the animals stays inside however wide the screen is.
  static const headerAlignment = Alignment(0, 0.8);

  static double headerHeight(BuildContext context) =>
      MediaQuery.paddingOf(context).top + 110;

  @override
  Widget build(BuildContext context) {
    final background = context.colors.background;

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          Illustration.landscape(context),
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
                stops: const [0.78, 1],
                colors: [background.withValues(alpha: 0), background],
              ),
            ),
          ),
      ],
    );
  }
}
