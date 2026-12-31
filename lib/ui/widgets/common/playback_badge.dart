import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../providers/playback_provider.dart';

/// Shows on top of a station logo whether that station is loading, playing or
/// paused. Other stations are left as they are.
class PlaybackBadge extends ConsumerWidget {
  final String stationuuid;
  final BorderRadius borderRadius;
  final Widget child;

  const PlaybackBadge({
    super.key,
    required this.stationuuid,
    required this.borderRadius,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (isCurrent, isPlaying, isBuffering) = ref.watch(
      playbackProvider.select((p) {
        final isCurrent = p.currentStation?.stationuuid == stationuuid;
        return (
          isCurrent,
          isCurrent && p.isPlaying,
          isCurrent && p.isBuffering,
        );
      }),
    );
    if (!isCurrent) return child;

    return Stack(
      children: [
        child,
        Positioned.fill(
          child: DecoratedBox(
            // Darkens the logo so that the indicator reads on any of them.
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: borderRadius,
            ),
            child: Center(
              child: isBuffering
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : isPlaying
                  ? const _AnimatedMiniVisualizer(color: Colors.white)
                  : const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AnimatedMiniVisualizer extends StatefulWidget {
  final Color color;
  const _AnimatedMiniVisualizer({required this.color});

  @override
  State<_AnimatedMiniVisualizer> createState() =>
      _AnimatedMiniVisualizerState();
}

class _AnimatedMiniVisualizerState extends State<_AnimatedMiniVisualizer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final List<double> _heights = [12.0, 18.0, 8.0, 14.0];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(4, (index) {
            final double value = (index % 2 == 0)
                ? _controller.value
                : 1.0 - _controller.value;
            final double h = 4 + (_heights[index] - 4) * value;

            return Container(
              width: 3.5,
              height: h,
              margin: const EdgeInsets.only(left: 2.5),
              decoration: BoxDecoration(
                color: widget.color,
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        );
      },
    );
  }
}
