import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Keeps the status bar readable over whatever scrolls below it.
class StatusBarScrim extends StatelessWidget {
  const StatusBarScrim({super.key});

  static double height(BuildContext context) =>
      MediaQuery.paddingOf(context).top + 24;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            // Solid enough behind the clock and the icons.
            stops: const [0, 0.6, 1],
            colors: [
              context.colors.background.withValues(alpha: 0.9),
              context.colors.background.withValues(alpha: 0.7),
              context.colors.background.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}
