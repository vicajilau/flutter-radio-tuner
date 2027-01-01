import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The first sliver of a list, of a fixed [height] that grows as the list is
/// pulled down, so that no gap opens above it.
class StretchyHeader extends StatelessWidget {
  const StretchyHeader({super.key, required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        // Negative by as much as the list has been pulled past its start.
        final pull = -math.min(0.0, constraints.overlap);
        return SliverToBoxAdapter(
          child: SizedBox(
            height: height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  top: -pull,
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: child,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
