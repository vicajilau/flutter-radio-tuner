import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Opaque rounded surface with a soft shadow, the base of chips and panels.
class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.color,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.padding = EdgeInsets.zero,
    this.width,
    this.border,
    this.floating = false,
  });

  final Widget child;
  final Color? color;
  final BorderRadiusGeometry borderRadius;
  final EdgeInsetsGeometry padding;
  final double? width;
  final Border? border;

  /// Lifts the surface off the content that passes below it.
  final bool floating;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: width,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: floating ? (isDark ? 0.5 : 0.16) : (isDark ? 0 : 0.06),
            ),
            blurRadius: floating ? 24 : 6,
            offset: Offset(0, floating ? 8 : 2),
          ),
        ],
      ),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? context.colors.surface,
          borderRadius: borderRadius,
          border: border,
        ),
        child: child,
      ),
    );
  }
}
