import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../extensions/context_l10n.dart';
import '../../screens/night_screen.dart';

/// Makes the header the way into the night screen, with a small moon that
/// hints at it.
class NightEntrance extends ConsumerWidget {
  const NightEntrance({
    super.key,
    required this.isShown,
    required this.children,
  });

  /// False while the header is still on its way.
  final bool isShown;

  /// What the header is made of.
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      button: true,
      label: context.l10n.nightSounds,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: isShown ? () => unawaited(openNightScreen(context, ref)) : null,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ...children,
            if (isShown)
              Positioned(
                top: MediaQuery.paddingOf(context).top + 8,
                right: 12,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0x66080E20),
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(7),
                    child: Icon(
                      Icons.bedtime_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
