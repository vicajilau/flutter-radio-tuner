import '../../l10n/app_localizations.dart';
import '../../providers/playback_provider.dart';

/// Text shown to the user for each playback error.
extension PlaybackErrorL10n on PlaybackError {
  String message(AppLocalizations l10n) => switch (this) {
    PlaybackError.noInternet => l10n.noInternet,
    PlaybackError.streamOffline => l10n.streamOffline,
    PlaybackError.playbackError => l10n.connectionError,
  };
}
