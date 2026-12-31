import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/illustration.dart';

/// Decorative waves that move while audio is playing.
class Visualizer extends StatefulWidget {
  const Visualizer({
    super.key,
    required this.isPlaying,
    this.height = 120.0,
    this.width = double.infinity,
  });

  final bool isPlaying;
  final double height;
  final double width;

  @override
  State<Visualizer> createState() => _VisualizerState();
}

/// State management for the [Visualizer] repeating animation loop controller.
class _VisualizerState extends State<Visualizer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    if (widget.isPlaying) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant Visualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        _controller.repeat();
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          size: Size(widget.width, widget.height),
          painter: WaveformPainter(
            animationValue: _controller.value,
            isPlaying: widget.isPlaying,
            front: colors.accent,
            middle: colors.primary,
            back: Illustration.amber,
          ),
        );
      },
    );
  }
}

/// Paints three overlapping sine waves that move while the radio plays, and a
/// nearly flat line otherwise. They are decorative: the audio is not measured.
class WaveformPainter extends CustomPainter {
  WaveformPainter({
    required this.animationValue,
    required this.isPlaying,
    required this.front,
    required this.middle,
    required this.back,
  });

  final double animationValue;
  final bool isPlaying;

  /// Colors of the three waves.
  final Color front;
  final Color middle;
  final Color back;

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height / 2;
    final width = size.width;

    // Draw background subtle glow
    final glowPaint = Paint()
      ..color = front.withValues(alpha: 0.02)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), glowPaint);

    // If not playing, draw a simple straight line with tiny noise
    if (!isPlaying) {
      final flatPaint = Paint()
        ..color = front.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;

      final path = Path();
      path.moveTo(0, midY);
      for (double x = 0; x <= width; x += 5) {
        final y = midY + 1.5 * math.sin(x * 0.05);
        path.lineTo(x, y);
      }
      canvas.drawPath(path, flatPaint);
      return;
    }

    // Parameters for 3 overlapping waves
    final waves = [
      _WaveParam(
        amplitude: size.height * 0.28,
        frequency: 0.025,
        phaseShift: animationValue * 2 * math.pi * 2,
        color: front.withValues(alpha: 0.7),
        strokeWidth: 2.5,
      ),
      _WaveParam(
        amplitude: size.height * 0.20,
        frequency: 0.038,
        phaseShift: -animationValue * 2 * math.pi * 1.5 + 1.0,
        color: middle.withValues(alpha: 0.5),
        strokeWidth: 2.0,
      ),
      _WaveParam(
        amplitude: size.height * 0.15,
        frequency: 0.052,
        phaseShift: animationValue * 2 * math.pi * 1.0 + 2.5,
        color: back.withValues(alpha: 0.4),
        strokeWidth: 1.5,
      ),
    ];

    for (var wave in waves) {
      final paint = Paint()
        ..color = wave.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = wave.strokeWidth
        ..strokeCap = StrokeCap.round;

      final path = Path();

      // Start path
      path.moveTo(0, midY);

      // Draw sine wave across width
      for (double x = 0; x <= width; x += 2) {
        // Fade out amplitude at the edges for a clean look
        final edgeFade = math.sin((x / width) * math.pi);

        final y =
            midY +
            wave.amplitude *
                math.sin(x * wave.frequency + wave.phaseShift) *
                edgeFade;

        path.lineTo(x, y);
      }

      // Draw glowing shadow under the wave
      if (wave.strokeWidth > 2.0) {
        final shadowPaint = Paint()
          ..color = wave.color.withValues(alpha: 0.15)
          ..style = PaintingStyle.stroke
          ..strokeWidth = wave.strokeWidth * 4
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
        canvas.drawPath(path, shadowPaint);
      }

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant WaveformPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.isPlaying != isPlaying ||
        oldDelegate.front != front ||
        oldDelegate.middle != middle ||
        oldDelegate.back != back;
  }
}

/// Internal data model parameterizing a single sine wave's height, density, and speed.
class _WaveParam {
  _WaveParam({
    required this.amplitude,
    required this.frequency,
    required this.phaseShift,
    required this.color,
    required this.strokeWidth,
  });

  final double amplitude;
  final double frequency;
  final double phaseShift;
  final Color color;
  final double strokeWidth;
}
