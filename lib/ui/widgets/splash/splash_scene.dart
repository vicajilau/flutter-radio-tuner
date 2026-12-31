import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/illustration.dart';
import '../common/landscape.dart';

/// The illustration. On a tall screen it sits at the bottom, a bit wider
/// than the screen, and its sky carries on into the background above it.
/// On the way out it shrinks into the header of the home screen.
class SplashScene extends StatelessWidget {
  const SplashScene({super.key, required this.exit, required this.scale});

  /// Progress of the way out.
  final Animation<double> exit;

  /// Zoom of the picture while the screen appears.
  final Animation<double> scale;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: _scene);

  Widget _scene(BuildContext context, BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final height = constraints.maxHeight;
    final side = max(width, min(width * 1.5, height * 0.72));
    final start = width >= height
        ? Rect.fromLTWH(0, 0, width, height)
        : Rect.fromLTWH((width - side) / 2, height - side, side, side);
    final end = Rect.fromLTWH(0, 0, width, Landscape.headerHeight(context));
    final picture = Illustration.splash(context);

    return AnimatedBuilder(
      animation: exit,
      builder: (context, _) {
        final t = Curves.easeInOutSine.transform(exit.value);
        final alignment = Alignment.lerp(
          const Alignment(0, -0.2),
          Landscape.headerAlignment,
          t,
        )!;
        // The edges dissolve, so that the picture does not end in straight
        // lines. The upper one is gone by the time it reaches the top.
        final top = 0.15 * (1 - t);
        final bottom = 0.45 * min(1.0, t * 4);

        return Stack(
          children: [
            Positioned.fromRect(
              rect: Rect.lerp(start, end, t)!,
              child: ScaleTransition(
                scale: scale,
                alignment: Alignment.bottomCenter,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0, top, 1 - bottom, 1],
                    colors: [
                      Colors.black.withValues(alpha: top == 0 ? 1 : 0),
                      Colors.black,
                      Colors.black,
                      Colors.black.withValues(alpha: bottom == 0 ? 1 : 0),
                    ],
                  ).createShader(bounds),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        picture,
                        fit: BoxFit.cover,
                        alignment: alignment,
                      ),
                      // The tower fades away, leaving the village alone.
                      if (t > 0)
                        Opacity(
                          opacity: t,
                          child: Landscape(alignment: alignment, fadeOut: true),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
