import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_theme.dart';
import '../extensions/context_l10n.dart';
import '../widgets/common/app_annotated_region.dart';
import '../widgets/common/landscape.dart';
import '../widgets/common/surface_card.dart';

final _privacyPolicy = Uri.parse(
  'https://vicajilau.github.io/flutter-radio-tuner/privacy.html',
);

/// Where the name of the app comes from, and its privacy policy.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final top = MediaQuery.paddingOf(context).top;
    final text = Theme.of(context).textTheme;
    final story = text.bodyLarge?.copyWith(
      color: context.colors.textSecondary,
      height: 1.6,
    );

    return AppAnnotatedRegion(
      child: Scaffold(
        body: Stack(
          children: [
            ListView(
              padding: EdgeInsets.zero,
              children: [
                SizedBox(
                  // Leaves room for the story also with the device on its side.
                  height: math.min(screen.height * 0.42, screen.width),
                  child: const Landscape(
                    alignment: Alignment.bottomCenter,
                    fadeOut: true,
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(32, 12, 32, 32),
                    child: Column(
                      children: [
                        Text(
                          'Las Fuesas',
                          textAlign: TextAlign.center,
                          style: text.headlineLarge?.copyWith(
                            color: context.colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.l10n.aboutPlace,
                          textAlign: TextAlign.center,
                          style: text.titleMedium?.copyWith(
                            color: context.colors.primary,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          context.l10n.aboutStory,
                          textAlign: TextAlign.center,
                          style: story,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          context.l10n.aboutWish,
                          textAlign: TextAlign.center,
                          style: story,
                        ),
                        const SizedBox(height: 32),
                        TextButton.icon(
                          onPressed: () => unawaited(_openPolicy(context)),
                          icon: const Icon(Icons.shield_outlined, size: 18),
                          label: Text(context.l10n.privacyPolicy),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              top: top + 12,
              left: MediaQuery.paddingOf(context).left + 12,
              child: SurfaceCard(
                borderRadius: BorderRadius.circular(24),
                child: BackButton(color: context.colors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openPolicy(BuildContext context) async {
    var isOpen = false;
    try {
      isOpen = await launchUrl(
        _privacyPolicy,
        // Over the app, so that going back does not pass through whatever
        // else is open in the browser.
        mode: LaunchMode.inAppBrowserView,
      );
    } catch (e) {
      debugPrint('Privacy policy not opened: $e');
    }
    if (isOpen || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.couldNotOpen(_privacyPolicy.toString())),
        backgroundColor: Colors.redAccent,
      ),
    );
  }
}
