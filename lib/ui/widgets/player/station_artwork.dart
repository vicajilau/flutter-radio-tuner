import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/station_model.dart';
import '../common/station_logo.dart';

/// The logo of the station, large.
class StationArtwork extends StatelessWidget {
  final Station station;
  final double size;

  const StationArtwork({super.key, required this.station, required this.size});

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: 'logo_${station.stationuuid}',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 36,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: ColoredBox(
            // Many station logos are transparent, and would be lost on the illustration.
            color: Colors.white,
            child: StationLogo(
              station: station,
              placeholder: RadioPlaceholder(
                iconSize: 70,
                color: context.colors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
