import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/illustration.dart';

/// Two frogs that hop to and fro on the grass of the illustration.
///
/// Laid over the picture, which it follows as it is framed with [alignment].
class Frogs extends StatelessWidget {
  const Frogs({super.key, required this.clock, required this.alignment});

  final Animation<double> clock;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _FrogsPainter(clock, alignment));
}

class _FrogsPainter extends CustomPainter {
  _FrogsPainter(this.clock, this.alignment) : super(repaint: clock);

  final Animation<double> clock;
  final Alignment alignment;

  /// The two spots each frog hops between, as fractions of the side of the
  /// picture, and when it leaves the first one.
  static const _frogs = [
    (Offset(0.24, 0.915), Offset(0.36, 0.885), 0.05),
    (Offset(0.79, 0.865), Offset(0.66, 0.905), 0.19),
  ];

  /// Part of a turn of the clock that a hop takes.
  static const _hop = 0.1;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.longestSide;
    final picture = alignment.inscribe(Size.square(side), Offset.zero & size);

    for (final (first, second, start) in _frogs) {
      // Out early in each turn of the clock, and back half a turn later.
      final time = (clock.value - start) % 1;
      final back = time >= 0.5;
      final from = back ? second : first;
      final to = back ? first : second;
      final progress = ((time % 0.5) / _hop).clamp(0.0, 1.0);
      final height = math.sin(math.pi * progress);

      final ground = picture.topLeft + Offset.lerp(from, to, progress)! * side;
      canvas
        ..save()
        ..translate(ground.dx, ground.dy - height * side * 0.07)
        // Looking where it is going.
        ..scale(to.dx < from.dx ? -1 : 1, 1);
      _frog(canvas, side * 0.028, height);
      canvas.restore();
    }
  }

  /// A frog facing right, sitting at the origin. [stretch] goes from 0, sitting,
  /// to 1, at the top of a hop.
  void _frog(Canvas canvas, double unit, double stretch) {
    final skin = Paint()..color = const Color(0xFF6CC24A);
    final belly = Paint()..color = const Color(0xFFD9EE9A);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * 0.14
      ..strokeCap = StrokeCap.round
      ..color = Illustration.ink;

    void shape(Rect oval, Paint fill) => canvas
      ..drawOval(oval, fill)
      ..drawOval(oval, line);

    // Hind leg: folded when sitting, trailing behind in the air.
    final hip = Offset(-unit * 0.5, -unit * 0.35);
    final knee = Offset.lerp(
      Offset(-unit * 1.15, -unit * 0.75),
      Offset(-unit * 1.3, unit * 0.1),
      stretch,
    )!;
    final foot = Offset.lerp(
      Offset(-unit * 0.45, unit * 0.05),
      Offset(-unit * 1.75, unit * 0.45),
      stretch,
    )!;
    final leg = Path()
      ..moveTo(hip.dx, hip.dy)
      ..lineTo(knee.dx, knee.dy)
      ..lineTo(foot.dx, foot.dy);
    canvas
      ..drawPath(
        leg,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * 0.48
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Illustration.ink,
      )
      ..drawPath(
        leg,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * 0.28
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = skin.color,
      );

    shape(
      Rect.fromCenter(
        center: Offset(0, -unit * 0.62),
        width: unit * (2 + 0.4 * stretch),
        height: unit * (1.35 - 0.25 * stretch),
      ),
      skin,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(unit * 0.3, -unit * 0.35),
        width: unit * 1.1,
        height: unit * 0.55,
      ),
      belly,
    );
    // Front leg.
    canvas.drawLine(
      Offset(unit * 0.55, -unit * 0.35),
      Offset(unit * (0.7 + 0.5 * stretch), unit * 0.05),
      line..strokeWidth = unit * 0.24,
    );
    line.strokeWidth = unit * 0.14;

    for (final x in [unit * 0.3, unit * 0.85]) {
      final eye = Offset(x, -unit * 1.28);
      shape(
        Rect.fromCircle(center: eye, radius: unit * 0.34),
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        eye + Offset(unit * 0.08, 0),
        unit * 0.15,
        Paint()..color = Illustration.ink,
      );
    }
    // Smile.
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(unit * 0.55, -unit * 0.85),
        radius: unit * 0.35,
      ),
      0.5,
      1.6,
      false,
      line,
    );
  }

  @override
  bool shouldRepaint(_FrogsPainter old) => old.alignment != alignment;
}
