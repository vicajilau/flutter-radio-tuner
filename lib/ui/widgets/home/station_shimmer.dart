import 'package:material_ui/material_ui.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/theme/app_theme.dart';

/// Loading placeholder widget that displays a shimmering bone skeleton layout.
/// Used to represent loading states for station lists.
class StationShimmer extends StatelessWidget {
  const StationShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    // Tinted with the text color, so that it shows in both themes.
    final tint = context.colors.textPrimary;
    return Shimmer.fromColors(
      baseColor: tint.withValues(alpha: 0.05),
      highlightColor: tint.withValues(alpha: 0.11),
      child: Column(
        children: List.generate(
          5,
          (index) => Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Container(
              height: 72,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
