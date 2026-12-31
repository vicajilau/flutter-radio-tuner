import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/browser_provider.dart';
import '../../extensions/context_l10n.dart';
import '../common/surface_card.dart';

/// Field to search stations by name, once the user stops typing.
class StationSearchBar extends ConsumerStatefulWidget {
  const StationSearchBar({
    super.key,
    required this.controller,
    required this.onReset,
  });

  final TextEditingController controller;

  /// Clears the search and the filters.
  final VoidCallback onReset;

  @override
  ConsumerState<StationSearchBar> createState() => _StationSearchBarState();
}

class _StationSearchBarState extends ConsumerState<StationSearchBar> {
  final FocusNode _focusNode = FocusNode();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_cancelIfEmptied);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_cancelIfEmptied);
    _debounce?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  /// The text can be cleared from outside, which leaves nothing to search.
  void _cancelIfEmptied() {
    if (widget.controller.text.isEmpty) _debounce?.cancel();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    if (value.isEmpty) {
      _search(value);
    } else {
      _debounce = Timer(
        const Duration(milliseconds: 500),
        () => _search(value),
      );
    }
  }

  void _search(String value) =>
      ref.read(browserProvider.notifier).search(query: value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
      child: SurfaceCard(
        borderRadius: BorderRadius.circular(23),
        child: TextField(
          controller: widget.controller,
          focusNode: _focusNode,
          onChanged: _onChanged,
          style: TextStyle(color: context.colors.textPrimary),
          decoration: InputDecoration(
            hintText: context.l10n.searchPlaceholder,
            hintStyle: TextStyle(color: context.colors.textMuted),
            prefixIcon: Icon(Icons.search, color: context.colors.textSecondary),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: widget.controller,
              builder: (context, value, child) {
                return value.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.clear,
                          color: context.colors.textSecondary,
                        ),
                        onPressed: () {
                          widget.onReset();
                          _focusNode.unfocus();
                        },
                      )
                    : const SizedBox.shrink();
              },
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
    );
  }
}
