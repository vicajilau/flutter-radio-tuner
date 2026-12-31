import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Heading of a home screen section.
class SectionHeader extends StatelessWidget {
  final String title;

  /// Button at the end of the heading.
  final Widget? action;

  const SectionHeader(this.title, {super.key, this.action});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontSize: 19, color: context.colors.textPrimary),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
