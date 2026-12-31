import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Soft patches of the brand colors behind the content.
class AmbientGlow extends StatelessWidget {
  const AmbientGlow({super.key});

  @override
  Widget build(BuildContext context) {
    // Light backgrounds wash the colors out.
    final strength = Theme.of(context).brightness == Brightness.dark ? 1 : 1.3;

    Widget glow(Alignment center, Color color, double alpha) => DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: center,
          radius: 0.9,
          colors: [
            color.withValues(alpha: alpha * strength),
            color.withValues(alpha: 0),
          ],
        ),
      ),
    );

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          glow(const Alignment(-1.2, -1), context.colors.primaryStart, 0.36),
          glow(const Alignment(1.3, -0.1), context.colors.primaryEnd, 0.28),
          glow(const Alignment(-1, 0.9), context.colors.primaryStart, 0.24),
        ],
      ),
    );
  }
}
