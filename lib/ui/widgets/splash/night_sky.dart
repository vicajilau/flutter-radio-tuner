import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Stars that twinkle over the top of the screen, and one that falls.
class NightSky extends StatelessWidget {
  const NightSky({super.key, required this.clock});

  final Animation<double> clock;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _SkyPainter(clock));
}

class _SkyPainter extends CustomPainter {
  _SkyPainter(this.clock) : super(repaint: clock);

  final Animation<double> clock;

  /// Position as fractions of the screen, radius, twinkles in each turn of the
  /// clock and the moment of the first one.
  static const _stars = [
    (0.08, 0.07, 3.0, 4, 0.00),
    (0.22, 0.17, 2.0, 5, 0.35),
    (0.36, 0.05, 2.5, 3, 0.70),
    (0.55, 0.20, 1.8, 6, 0.15),
    (0.68, 0.06, 3.2, 4, 0.55),
    (0.83, 0.15, 2.2, 5, 0.85),
    (0.93, 0.05, 1.8, 3, 0.25),
    (0.14, 0.27, 1.8, 6, 0.60),
    (0.45, 0.29, 2.0, 4, 0.45),
    (0.90, 0.26, 2.6, 5, 0.05),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (x, y, radius, twinkles, start) in _stars) {
      final light =
          0.5 + 0.5 * math.sin(2 * math.pi * (twinkles * clock.value + start));
      _star(
        canvas,
        Offset(x * size.width, y * size.height),
        radius * (0.7 + 0.6 * light),
        0.25 + 0.75 * light,
      );
    }
    _fallingStar(canvas, size);
  }

  /// Four pointed, like the ones drawn in the illustration.
  void _star(Canvas canvas, Offset at, double radius, double opacity) {
    final long = radius * 2.4;
    final path = Path()
      ..moveTo(at.dx, at.dy - long)
      ..quadraticBezierTo(at.dx, at.dy, at.dx + long, at.dy)
      ..quadraticBezierTo(at.dx, at.dy, at.dx, at.dy + long)
      ..quadraticBezierTo(at.dx, at.dy, at.dx - long, at.dy)
      ..quadraticBezierTo(at.dx, at.dy, at.dx, at.dy - long);
    final paint = Paint()..color = Colors.white.withValues(alpha: opacity);

    canvas
      ..drawPath(path, paint)
      ..drawCircle(at, radius * 0.6, paint);
  }

  /// Crosses a corner of the sky early in each turn of the clock.
  void _fallingStar(Canvas canvas, Size size) {
    final progress = (clock.value - 0.1) / 0.12;
    if (progress < 0 || progress > 1) return;

    final from = Offset(size.width * 0.95, size.height * 0.03);
    final to = Offset(size.width * 0.55, size.height * 0.18);
    final head = Offset.lerp(from, to, progress)!;
    final tail = Offset.lerp(from, to, math.max(0, progress - 0.3))!;

    canvas.drawLine(
      tail,
      head,
      Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: math.sin(math.pi * progress)),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ).createShader(Rect.fromPoints(tail, head)),
    );
  }

  @override
  bool shouldRepaint(_SkyPainter old) => false;
}
