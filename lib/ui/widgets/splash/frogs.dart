import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Two frogs that hop about at the bottom of the illustration.
class Frogs extends StatelessWidget {
  const Frogs({super.key, required this.clock, required this.alignment});

  static const sitting = 'assets/frog_sit.png';
  static const jumping = 'assets/frog_jump.png';

  final Animation<double> clock;

  /// How the picture underneath is aligned, to place the frogs on it.
  final Alignment alignment;

  /// Where each frog sits and where it hops to, as fractions of the picture,
  /// and the moment of the first hop.
  static const _frogs = [
    (Offset(0.23, 0.875), Offset(0.31, 0.915), 0.05),
    (Offset(0.78, 0.915), Offset(0.69, 0.87), 0.19),
  ];

  /// Length of a hop and its height, the first as a fraction of a turn of the
  /// clock and the second of the picture.
  static const _hop = 0.1;
  static const _height = 0.07;

  /// Widths of the two drawings, which share one scale.
  static const _sittingWidth = 0.085;
  static const _jumpingWidth = _sittingWidth * 311 / 208;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      // The picture is square and covers the whole space.
      final picture = alignment.inscribe(
        Size.square(size.longestSide),
        Offset.zero & size,
      );
      return AnimatedBuilder(
        animation: clock,
        builder: (context, _) => Stack(
          children: [
            for (final (home, away, start) in _frogs)
              _frog(picture, home, away, start),
          ],
        ),
      );
    },
  );

  /// Hops away early in each turn of the clock and back half a turn later.
  Widget _frog(Rect picture, Offset home, Offset away, double start) {
    final elapsed = (clock.value - start) % 1;
    final returning = elapsed >= 0.5;
    final progress = (elapsed % 0.5) / _hop;
    final isJumping = progress < 1;

    final from = returning ? away : home;
    final to = returning ? home : away;
    final along = math.min(progress, 1.0);
    final at = Offset.lerp(from, to, along)!;
    final lift = isJumping ? math.sin(math.pi * along) * _height : 0.0;

    // In the air it looks where it is going; once down, where it goes next.
    final heading = (to.dx - from.dx).sign * (isJumping ? 1 : -1);
    final width = picture.width * (isJumping ? _jumpingWidth : _sittingWidth);
    final ground = Offset(
      picture.left + at.dx * picture.width,
      picture.top + (at.dy - lift) * picture.height,
    );

    return Positioned(
      left: ground.dx - width / 2,
      bottom: picture.bottom + picture.top - ground.dy,
      width: width,
      child: Transform.rotate(
        // The nose drops as it comes down.
        angle: isJumping ? heading * 0.35 * along : 0,
        child: Transform.flip(
          flipX: heading < 0,
          child: Image.asset(isJumping ? jumping : sitting),
        ),
      ),
    );
  }
}
