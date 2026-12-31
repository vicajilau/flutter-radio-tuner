import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/illustration.dart';
import '../common/landscape.dart';
import '../home/status_bar_scrim.dart';
import 'antenna_signal.dart';
import 'crickets.dart';
import 'frogs.dart';
import 'night_sky.dart';

/// The illustration. On a tall screen it sits at the bottom, a bit wider
/// than the screen, and its sky carries on into the background above it.
/// On the way out it shrinks into the header of the home screen.
class SplashScene extends StatelessWidget {
  const SplashScene({
    super.key,
    required this.exit,
    required this.scale,
    required this.clock,
  });

  /// Turns over and over, to move what is drawn on the picture.
  final Animation<double> clock;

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
        // lines. Both are gone on arrival, to match the home screen exactly:
        // there the header fades into the background on its own.
        final top = 0.15 * (1 - t);
        final bottom = 0.45 * min(min(1.0, t * 4), (1 - t) * 2.5);

        return Stack(
          children: [
            if (Theme.of(context).brightness == Brightness.dark)
              Positioned.fill(
                child: Opacity(
                  opacity: 1 - t,
                  child: NightSky(clock: clock),
                ),
              ),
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
                      AntennaSignal(clock: clock, alignment: alignment),
                      // Frogs by day, crickets by night.
                      if (Theme.of(context).brightness == Brightness.light)
                        Frogs(clock: clock, alignment: alignment)
                      else
                        Crickets(clock: clock, alignment: alignment),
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
            // The home screen shades the status bar over its header, so the
            // shade arrives with the picture.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: StatusBarScrim.height(context),
              child: Opacity(opacity: t, child: const StatusBarScrim()),
            ),
          ],
        );
      },
    );
  }
}
