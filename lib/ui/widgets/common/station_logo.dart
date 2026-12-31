import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/station_model.dart';

/// The logo of a station. Stations without one, or whose logo cannot be
/// loaded, show [placeholder] instead.
class StationLogo extends StatelessWidget {
  final Station station;
  final Widget placeholder;
  final double? size;

  const StationLogo({
    super.key,
    required this.station,
    required this.placeholder,
    this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Image.network(
      station.favicon,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) =>
          SizedBox(width: size, height: size, child: placeholder),
    );
  }
}

/// A radio drawn where the logo should be.
class RadioPlaceholder extends StatelessWidget {
  final double iconSize;

  /// Color of the icon, muted by default.
  final Color? color;

  const RadioPlaceholder({super.key, required this.iconSize, this.color});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.colors.surfaceLight,
      child: Center(
        child: Icon(
          Icons.radio,
          size: iconSize,
          color: color ?? context.colors.textSecondary.withValues(alpha: 0.6),
        ),
      ),
    );
  }
}

/// The first letter of the name, drawn where the logo should be.
class InitialPlaceholder extends StatelessWidget {
  final Station station;
  final double fontSize;
  final Color color;

  const InitialPlaceholder({
    super.key,
    required this.station,
    required this.fontSize,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        station.name.isNotEmpty ? station.name[0].toUpperCase() : 'R',
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}
