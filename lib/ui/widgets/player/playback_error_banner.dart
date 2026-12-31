import 'package:material_ui/material_ui.dart';

import '../../../core/extensions/context_l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../providers/playback_provider.dart';

/// Tells why the station cannot be heard.
class PlaybackErrorBanner extends StatelessWidget {
  final PlaybackError error;

  const PlaybackErrorBanner({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.redAccent.withValues(alpha: 0.3),
            width: 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              color: Colors.redAccent,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                error == PlaybackError.noInternet
                    ? context.l10n.noInternet
                    : (error == PlaybackError.streamOffline
                          ? context.l10n.streamOffline
                          : context.l10n.connectionError),
                textAlign: TextAlign.left,
                style: TextStyle(
                  color: context.colors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
