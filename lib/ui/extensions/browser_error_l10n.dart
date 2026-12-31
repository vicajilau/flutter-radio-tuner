import '../../l10n/app_localizations.dart';
import '../../providers/browser_provider.dart';

/// Translated description of each [BrowserError].
extension BrowserErrorL10n on BrowserError {
  String message(AppLocalizations l10n) => switch (this) {
    BrowserError.loadFailed => l10n.loadFailed,
    BrowserError.searchFailed => l10n.searchFailed,
    BrowserError.refreshFailed => l10n.refreshFailed,
  };
}
