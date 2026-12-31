import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A note or a "z" that floats up from a point, fading in and out. To be laid
/// in a [Stack].
class RisingMark extends StatelessWidget {
  const RisingMark({
    super.key,
    required this.from,
    required this.progress,
    required this.rise,
    required this.drift,
    required this.size,
    required this.child,
  });

  /// Where its center starts.
  final Offset from;

  /// From 0 to 1. Nothing shows outside that range.
  final double progress;

  /// How far it goes up and sideways.
  final double rise;
  final double drift;

  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isVisible = progress > 0 && progress < 1;
    final sway = math.sin(2 * math.pi * progress) * size * 0.3;

    return Positioned(
      left: from.dx - size / 2 + drift * progress + sway,
      top: from.dy - size / 2 - rise * progress,
      child: Opacity(
        opacity: isVisible ? math.sin(math.pi * progress) : 0,
        child: child,
      ),
    );
  }
}
