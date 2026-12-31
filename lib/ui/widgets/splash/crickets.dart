import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../common/glowing_cricket.dart';
import '../common/rising_mark.dart';
import 'picture_rect.dart';

/// Two glowing crickets that sing on the rocks of the night illustration.
class Crickets extends StatelessWidget {
  const Crickets({super.key, required this.clock, required this.alignment});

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
          child: GlowingCricket(
            asset: isChirping ? GlowingCricket.singing : GlowingCricket.resting,
            width: width,
            light: light,
          ),
        ),
      ),
      if (isSinging)
        for (var note = 0; note < 2; note++)
          RisingMark(
            from:
                ground +
                Offset((looksLeft ? -0.35 : 0.35) * width, -width * 0.7),
            progress: progress * 1.4 - note * 0.35,
            rise: width * 0.8,
            drift: (looksLeft ? -0.2 : 0.2) * width,
            size: width * 0.3,
            child: Icon(
              Icons.music_note_rounded,
              size: width * 0.3,
              color: GlowingCricket.color,
              shadows: const [
                Shadow(color: GlowingCricket.color, blurRadius: 8),
              ],
            ),
          ),
    ];
  }
}
