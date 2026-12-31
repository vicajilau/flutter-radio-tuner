import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The antenna of the illustration on air: its light beats and the waves light
/// up one after another, outwards.
///
/// Laid over the picture, which it follows as it is framed with [alignment].
class AntennaSignal extends StatelessWidget {
  const AntennaSignal({
    super.key,
    required this.clock,
    required this.alignment,
  });

  final Animation<double> clock;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _SignalPainter(clock, alignment));
}

class _SignalPainter extends CustomPainter {
  _SignalPainter(this.clock, this.alignment) : super(repaint: clock);

  final Animation<double> clock;
  final Alignment alignment;

  // Where things are in the illustration, as fractions of its side.
  static const _light = Offset(0.5, 0.303);
  static const _lightRadius = 0.038;
  static const _waveRadii = [0.081, 0.131, 0.183, 0.251];
  static const _waveHalfAngle = 43 * math.pi / 180;

  /// Beats in each turn of the clock.
  static const _beats = 4;

  @override
  void paint(Canvas canvas, Size size) {
    // The square picture covers the box, as BoxFit.cover does.
    final side = size.longestSide;
    final picture = alignment.inscribe(Size.square(side), Offset.zero & size);
    final center = picture.topLeft + _light * side;
    final beat = (clock.value * _beats) % 1;

    canvas.drawCircle(
      center,
      side * _lightRadius * 2.2,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                const Color(0xFFFFD27A)
                    .withValues(alpha: 0.7 * _flash(beat, 0)),
                const Color(0x00FFD27A),
              ],
            ).createShader(
              Rect.fromCircle(
                center: center,
                radius: side * _lightRadius * 2.2,
              ),
            ),
    );

    for (final (index, radius) in _waveRadii.indexed) {
      final strength = _flash(beat, 0.16 * (index + 1));
      if (strength == 0) continue;

      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = side * 0.016
        ..color = Colors.white.withValues(alpha: 0.75 * strength)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, side * 0.008);
      final circle = Rect.fromCircle(center: center, radius: side * radius);
      for (final facing in const [0.0, math.pi]) {
        canvas.drawArc(
          circle,
          facing - _waveHalfAngle,
          2 * _waveHalfAngle,
          false,
          paint,
        );
      }
    }
  }

  /// From 0 to 1 and back, around the moment [at] of the beat.
  static double _flash(double beat, double at) {
    final distance = ((beat - at + 0.5) % 1 - 0.5).abs();
    const length = 0.22;
    return distance >= length
        ? 0
        : 0.5 + 0.5 * math.cos(math.pi * distance / length);
  }

  @override
  bool shouldRepaint(_SignalPainter old) => old.alignment != alignment;
}
