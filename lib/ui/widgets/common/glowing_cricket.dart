import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// A drawing of a cricket that gives off light.
class GlowingCricket extends StatelessWidget {
  const GlowingCricket({
    super.key,
    required this.asset,
    required this.width,
    required this.light,
  });

  static const resting = 'assets/cricket_rest.png';
  static const singing = 'assets/cricket_sing.png';

  static const color = Color(0xFFC6FF6B);

  final String asset;
  final double width;

  /// From 0, off, to 1.
  final double light;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      // The light it casts around, added to that of the picture.
      Positioned(
        left: -width * 0.75,
        right: -width * 0.75,
        top: -width * 0.45,
        bottom: -width * 0.55,
        child: DecoratedBox(
          decoration: BoxDecoration(
            backgroundBlendMode: BlendMode.plus,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: 0.55 * light),
                color.withValues(alpha: 0.2 * light),
                color.withValues(alpha: 0),
              ],
              stops: const [0, 0.5, 1],
            ),
          ),
        ),
      ),
      // Its own shape, blurred, as a rim of light. Twice, to make it dense.
      for (var layer = 0; layer < 2; layer++)
        ImageFiltered(
          imageFilter: ImageFilter.blur(
            sigmaX: width * 0.08,
            sigmaY: width * 0.08,
            tileMode: TileMode.decal,
          ),
          child: Image.asset(asset, color: color.withValues(alpha: light)),
        ),
      // The body lights up too.
      Image.asset(
        asset,
        color: color.withValues(alpha: 0.25 * light),
        colorBlendMode: BlendMode.srcATop,
      ),
    ],
  );
}
