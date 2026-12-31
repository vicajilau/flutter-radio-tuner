import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../providers/night_provider.dart';
import 'night_layout.dart';

/// Rain, leaves in the wind and glints on the stream, drawn over the scene
/// while each of them sounds. [clock] goes from 0 to 1 and everything repeats
/// with it.
class NightWeatherPainter extends CustomPainter {
  NightWeatherPainter({required this.clock, required this.sounds})
    : super(repaint: clock);

  final Animation<double> clock;
  final Set<NightSound> sounds;

  /// Points along the water, in pixels of the picture.
  static const _water = [
    Offset(455, 878),
    Offset(420, 895),
    Offset(360, 912),
    Offset(290, 932),
    Offset(330, 950),
    Offset(400, 965),
    Offset(465, 978),
    Offset(535, 992),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final picture = NightLayout.pictureIn(size);
    final scale = picture.width / NightLayout.size.width;

    if (sounds.contains(NightSound.stream)) _glints(canvas, picture, scale);
    if (sounds.contains(NightSound.wind)) _leaves(canvas, size, picture, scale);
    if (sounds.contains(NightSound.rain)) _rain(canvas, size);
  }

  /// A number from 0 to 1 that is always the same for [index].
  double _scatter(int index, double seed) => (index * seed) % 1;

  void _rain(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0x33101C38),
    );
    final drop = Paint()
      ..color = const Color(0x66BFD8FF)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 90; i++) {
      // A whole number of falls per turn of the clock, to repeat seamlessly.
      final fall = (clock.value * (26 + i % 5) + _scatter(i, 0.5698)) % 1;
      final from = Offset(
        _scatter(i, 0.7549) * (size.width + 60) - fall * 40,
        fall * (size.height + 40) - 20,
      );
      canvas.drawLine(from, from + const Offset(-3, 16), drop);
    }
  }

  void _leaves(Canvas canvas, Size size, Rect picture, double scale) {
    final leaf = Paint()..color = const Color(0xCC6E9A6A);
    for (var i = 0; i < 16; i++) {
      final way = (clock.value * (3 + i % 2) + _scatter(i, 0.618)) % 1;
      final start =
          picture.topLeft +
          Offset(120, 520 + _scatter(i, 0.3819) * 330) * scale;
      final at =
          start +
          Offset(
            way * size.width,
            (way * 120 + math.sin(way * 6 * math.pi + i) * 30) * scale,
          );
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(way * 2 * math.pi + i)
        ..drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: 13 * scale,
            height: 6 * scale,
          ),
          leaf,
        )
        ..restore();
    }
  }

  void _glints(Canvas canvas, Rect picture, double scale) {
    for (var i = 0; i < _water.length; i++) {
      final shine = math.sin(
        math.pi * ((clock.value * 12 + _scatter(i, 0.618)) % 1),
      );
      final at = picture.topLeft + _water[i] * scale;
      canvas.drawLine(
        at - Offset(14 * scale * shine, 0),
        at + Offset(14 * scale * shine, 0),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.7 * shine)
          ..strokeWidth = 2.5 * scale
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(NightWeatherPainter oldDelegate) =>
      oldDelegate.sounds != sounds;
}
