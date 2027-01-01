import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../extensions/context_l10n.dart';
import '../../screens/about_screen.dart';

/// A discreet "i" over the header, to what there is to know about the app.
class InfoButton extends StatelessWidget {
  const InfoButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.l10n.about,
      onPressed: () => unawaited(
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (context) => const AboutScreen()),
        ),
      ),
      // As big as the moon on the other side, with room around to be tapped.
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      style: IconButton.styleFrom(
        backgroundColor: const Color(0x66080E20),
        minimumSize: const Size.square(32),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      icon: const Icon(Icons.info_outline_rounded, size: 18),
      color: Colors.white,
    );
  }
}
