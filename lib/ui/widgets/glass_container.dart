import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Reusable glassmorphic UI container applying backdrop blur filter effects
/// and semi-transparent borders for modern design aesthetics.
class GlassContainer extends StatelessWidget {
  final Widget child;
  final double blur;
  final double opacity;
  final double borderOpacity;
  final BorderRadiusGeometry borderRadius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double? width;
  final double? height;
  final Border? border;
  final BoxShape shape;

  /// Tints the glass, in place of its plain translucent color.
  final Gradient? gradient;

  const GlassContainer({
    super.key,
    required this.child,
    this.blur = 16.0,
    this.opacity = 0.05,
    this.borderOpacity = 0.1,
    this.borderRadius = const BorderRadius.all(Radius.circular(24.0)),
    this.padding = const EdgeInsets.all(16.0),
    this.margin = EdgeInsets.zero,
    this.width,
    this.height,
    this.border,
    this.shape = BoxShape.rectangle,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // A diagonal sheen, as if lit from the top left. On a light background it
    // has to be stronger to be seen at all.
    final Gradient fill =
        gradient ??
        LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  Colors.white.withValues(alpha: opacity * 2.2),
                  Colors.white.withValues(alpha: opacity * 0.7),
                ]
              : [
                  Colors.white.withValues(alpha: 0.65),
                  Colors.white.withValues(alpha: 0.30),
                ],
        );

    final Color dynamicShadowColor = isDark
        ? Colors.black.withValues(alpha: 0.15)
        : const Color(0xFF3C3282).withValues(alpha: 0.12);

    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        shape: shape,
        borderRadius: shape == BoxShape.circle ? null : borderRadius,
        boxShadow: [
          BoxShadow(
            color: dynamicShadowColor,
            blurRadius: 24,
            spreadRadius: -4,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: shape == BoxShape.circle
            ? BorderRadius.circular(9999)
            : (borderRadius as BorderRadius),
        child: BackdropFilter(
          // Saturating what is seen through keeps its color alive after the blur.
          filter: ImageFilter.compose(
            outer: const ColorFilter.matrix(_saturate),
            inner: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          ),
          child: CustomPaint(
            foregroundPainter: border == null
                ? _RimPainter(
                    shape: shape,
                    borderRadius: borderRadius,
                    colors: isDark
                        ? [
                            Colors.white.withValues(alpha: borderOpacity * 4),
                            Colors.white.withValues(alpha: borderOpacity * 0.6),
                            Colors.white.withValues(alpha: borderOpacity * 0.6),
                            Colors.white.withValues(alpha: borderOpacity * 2),
                          ]
                        : [
                            Colors.white,
                            Colors.white.withValues(alpha: 0.7),
                            const Color(0xFF3C3282).withValues(alpha: 0.12),
                            Colors.white,
                          ],
                  )
                : null,
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                shape: shape,
                gradient: fill,
                borderRadius: shape == BoxShape.circle ? null : borderRadius,
                border: border,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Increases the saturation of what is behind the glass by 60%.
const List<double> _saturate = [
  1.4724, -0.4291, -0.0433, 0, 0, //
  -0.1276, 1.1709, -0.0433, 0, 0, //
  -0.1276, -0.4291, 1.5567, 0, 0, //
  0, 0, 0, 1, 0,
];

/// Draws the edge of the glass, catching the light on two opposite corners.
class _RimPainter extends CustomPainter {
  final BoxShape shape;
  final BorderRadiusGeometry borderRadius;
  final List<Color> colors;

  const _RimPainter({
    required this.shape,
    required this.borderRadius,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const width = 1.2;
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
        stops: const [0, 0.35, 0.65, 1],
      ).createShader(rect);

    if (shape == BoxShape.circle) {
      canvas.drawOval(rect.deflate(width / 2), paint);
    } else {
      final rrect = (borderRadius as BorderRadius).toRRect(rect);
      canvas.drawRRect(rrect.deflate(width / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_RimPainter oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.borderRadius != borderRadius ||
      !listEquals(oldDelegate.colors, colors);
}
