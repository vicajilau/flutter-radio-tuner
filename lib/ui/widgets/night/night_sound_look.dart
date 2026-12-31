import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../../models/night_sound.dart';
import 'night_layout.dart';

/// How each sound shows on the night screen.
extension NightSoundLook on NightSound {
  String label(AppLocalizations l10n) => switch (this) {
    NightSound.rain => l10n.soundRain,
    NightSound.thunder => l10n.soundThunder,
    NightSound.campfire => l10n.soundCampfire,
    NightSound.stream => l10n.soundStream,
    NightSound.wind => l10n.soundWind,
    NightSound.frogs => l10n.soundFrogs,
    NightSound.crickets => l10n.soundCrickets,
    NightSound.owls => l10n.soundOwls,
  };

  /// The part of the scene that turns it on and off, in pixels of the picture.
  Rect get area => switch (this) {
    NightSound.rain => NightLayout.leftCloud,
    NightSound.thunder => NightLayout.rightCloud,
    NightSound.campfire => NightLayout.campfire,
    NightSound.stream => NightLayout.stream,
    NightSound.wind => NightLayout.tree,
    NightSound.frogs => NightLayout.frog,
    NightSound.crickets => NightLayout.cricket,
    NightSound.owls => NightLayout.owls,
  };
}
