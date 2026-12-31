import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/station_model.dart';

/// Codec and quality of the stream.
class StreamDetails extends StatelessWidget {
  final Station station;

  const StreamDetails({super.key, required this.station});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (station.codec.isNotEmpty) ...[
          _buildBadge(context, station.codec.toUpperCase()),
          const SizedBox(width: 8),
        ],
        if (station.bitrate > 0)
          _buildBadge(context, '${station.bitrate} kbps'),
      ],
    );
  }

  Widget _buildBadge(BuildContext context, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: context.colors.surfaceLight,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: context.colors.textSecondary,
        ),
      ),
    );
  }
}
