import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/browser_provider.dart';
import '../../../core/theme/app_theme.dart';
import 'country_picker.dart';
import '../common/surface_card.dart';

/// Horizontal list widget for browsing and filtering radio stations by popular genres.
/// Displays interactive chips indicating selection states.
class GenreSelector extends ConsumerWidget {
  const GenreSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    debugPrint("Building GenreSelector");
    final tags = ref.watch(browserProvider.select((p) => p.tags));
    final selectedTag = ref.watch(browserProvider.select((p) => p.selectedTag));

    // Read here: read from the item builder, the chips would keep the old colors
    // when the theme changes.
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: SizedBox(
        height: MediaQuery.textScalerOf(context).scale(13) + 24,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          // The country filter goes first.
          itemCount: tags.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) return const CountryChip();
            final tag = tags[index - 1];
            final isSelected = selectedTag == tag;

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () =>
                    ref.read(browserProvider.notifier).search(tag: tag),
                child: SurfaceCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  borderRadius: BorderRadius.circular(14),
                  color: isSelected ? colors.primary : colors.surface,
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      _capitalize(tag),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? colors.background
                            : colors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  static String _capitalize(String tag) =>
      tag.isEmpty ? tag : '${tag[0].toUpperCase()}${tag.substring(1)}';
}
