import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import 'picture_rect.dart';

/// Two glowing crickets that sing on the rocks of the night illustration.
class Crickets extends StatelessWidget {
  const Crickets({super.key, required this.clock, required this.alignment});

  static const resting = 'assets/cricket_rest.png';
  static const singing = 'assets/cricket_sing.png';

  final Animation<double> clock;

  /// How the picture underneath is aligned, to place the crickets on it.
  final Alignment alignment;

  /// Where each cricket stands, as fractions of the picture, whether it looks
  /// left and the moment it starts to sing.
  static const _crickets = [
    (Offset(0.228, 0.875), false, 0.04),
    (Offset(0.772, 0.892), true, 0.27),
  ];

  /// Length of a song, as a fraction of a turn of the clock, and the chirps in
  /// it. Each cricket sings twice in a turn.
  static const _song = 0.2;
  static const _chirps = 3;

  static const _width = 0.092;
  static const _glow = Color(0xFFC6FF6B);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final picture = pictureRect(constraints.biggest, alignment);
      return AnimatedBuilder(
        animation: clock,
        builder: (context, _) => Stack(
          children: [
            for (final (spot, looksLeft, start) in _crickets)
              ..._cricket(constraints.biggest, picture, spot, looksLeft, start),
          ],
        ),
      );
    },
  );

  /// The cricket and the notes that come out of it.
  List<Widget> _cricket(
    Size size,
    Rect picture,
    Offset spot,
    bool looksLeft,
    double start,
  ) {
    final progress = ((clock.value - start) % 0.5) / _song;
    final isSinging = progress < 1;
    final isChirping = isSinging && (progress * _chirps) % 1 < 0.65;

    final width = picture.width * _width;
    final ground = picture.topLeft + spot * picture.width;
    // It breathes slowly, and flares up with each chirp.
    final breath = math.sin(2 * math.pi * (2 * clock.value + start));
    final light = isChirping ? 1.0 : 0.6 + 0.15 * breath;

    return [
      Positioned(
        left: ground.dx - width / 2,
        bottom: size.height - ground.dy,
        width: width,
        child: Transform.flip(
          flipX: looksLeft,
          child: _glowing(isChirping ? singing : resting, width, light),
        ),
      ),
      if (isSinging)
        for (var note = 0; note < 2; note++)
          _note(ground, width, looksLeft, progress * 1.4 - note * 0.35),
    ];
  }

  Widget _glowing(String asset, double width, double light) => Stack(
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
                _glow.withValues(alpha: 0.55 * light),
                _glow.withValues(alpha: 0.2 * light),
                _glow.withValues(alpha: 0),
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
          child: Image.asset(asset, color: _glow.withValues(alpha: light)),
        ),
      // The body lights up too.
      Image.asset(
        asset,
        color: _glow.withValues(alpha: 0.25 * light),
        colorBlendMode: BlendMode.srcATop,
      ),
    ],
  );

  /// Rises from the head and fades away.
  Widget _note(Offset ground, double width, bool looksLeft, double progress) {
    if (progress <= 0 || progress >= 1) return const SizedBox.shrink();

    final side = looksLeft ? -1 : 1;
    final size = width * 0.3;
    return Positioned(
      left:
          ground.dx -
          size / 2 +
          side * width * (0.35 + 0.2 * progress) +
          math.sin(2 * math.pi * progress) * size * 0.3,
      top: ground.dy - width * (0.85 + 0.8 * progress),
      child: Opacity(
        opacity: math.sin(math.pi * progress),
        child: Icon(
          Icons.music_note_rounded,
          size: size,
          color: _glow,
          shadows: const [Shadow(color: _glow, blurRadius: 8)],
        ),
      ),
    );
  }
}
