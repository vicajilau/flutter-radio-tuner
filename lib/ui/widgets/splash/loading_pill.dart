import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/illustration.dart';
import '../../extensions/context_l10n.dart';

/// Pill with a spinner, shown while the stations are being looked up.
class LoadingPill extends StatelessWidget {
  const LoadingPill({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Illustration.ink, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: context.colors.accent,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            context.l10n.resolvingNodes,
            style: TextStyle(
              fontFamily: AppFonts.display,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Illustration.ink,
            ),
          ),
        ],
      ),
    );
  }
}
