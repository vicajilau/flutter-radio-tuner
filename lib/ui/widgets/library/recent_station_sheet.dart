import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/station_model.dart';
import '../../../providers/browser_provider.dart';
import '../../../providers/favorites_provider.dart';
import '../../extensions/context_l10n.dart';
import '../common/sheet_handle.dart';
import '../common/surface_card.dart';

/// What can be done with a recently played station.
class RecentStationSheet extends ConsumerWidget {
  const RecentStationSheet({super.key, required this.station});

  final Station station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      favoritesProvider.select(
        (s) => s.favorites.any((f) => f.stationuuid == station.stationuuid),
      ),
    );

    return SurfaceCard(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      // The tiles paint their ripples on the closest material.
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                child: Text(
                  station.name.trim(),
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: context.colors.textPrimary),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _Option(
                icon: isFavorite ? Icons.favorite : Icons.favorite_border,
                label: isFavorite
                    ? context.l10n.removeFromFavorites
                    : context.l10n.addToFavorites,
                onTap: () => ref
                    .read(favoritesProvider.notifier)
                    .toggleFavorite(station),
              ),
              _Option(
                icon: Icons.close,
                label: context.l10n.removeFromRecent,
                onTap: () => ref
                    .read(browserProvider.notifier)
                    .removeFromHistory(station),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Row of the sheet, which closes once it is chosen.
class _Option extends StatelessWidget {
  const _Option({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      leading: Icon(icon, color: context.colors.textSecondary),
      title: Text(label, style: TextStyle(color: context.colors.textPrimary)),
      onTap: () {
        onTap();
        Navigator.pop(context);
      },
    );
  }
}
