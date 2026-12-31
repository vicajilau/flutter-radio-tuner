import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/di/di_providers.dart';
import '../../extensions/context_l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/country.dart';
import '../../../providers/browser_provider.dart';
import '../../extensions/country_l10n.dart';
import '../common/surface_card.dart';

/// Chip showing the country filter, which opens the list to change it.
class CountryChip extends ConsumerWidget {
  const CountryChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final country = ref.watch(browserProvider.select((s) => s.country));
    final label = country == null
        ? context.l10n.wholeWorld
        : '${country.flag} ${context.countryName(country.code, country.name)}';

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const CountrySheet(),
        ),
        child: SurfaceCard(
          padding: const EdgeInsets.only(left: 14, right: 8),
          borderRadius: BorderRadius.circular(14),
          color: context.colors.primary,
          child: Row(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 180),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.colors.background,
                  ),
                ),
              ),
              Icon(Icons.arrow_drop_down, color: context.colors.background),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet to pick the country to show stations from.
class CountrySheet extends ConsumerStatefulWidget {
  const CountrySheet({super.key});

  @override
  ConsumerState<CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends ConsumerState<CountrySheet> {
  late final Future<List<Country>> _countries = ref
      .read(stationRepositoryProvider)
      .getCountries();
  String _filter = '';

  void _select(Country? country) {
    ref.read(browserProvider.notifier).selectCountry(country);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(browserProvider.select((s) => s.country));
    // The country of the device is listed first.
    final ownCode = PlatformDispatcher.instance.locale.countryCode;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Material(
          color: context.colors.surface.withValues(alpha: 0.85),
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.7,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                    child: TextField(
                      onChanged: (value) =>
                          setState(() => _filter = value.trim().toLowerCase()),
                      decoration: InputDecoration(
                        hintText: context.l10n.searchCountry,
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: FutureBuilder<List<Country>>(
                      future: _countries,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        final all = snapshot.data ?? const <Country>[];
                        // Both names are searched, ignoring accents.
                        final wanted = _plain(_filter);
                        final matching = all.where(
                          (c) =>
                              _plain(c.name).contains(wanted) ||
                              _plain(_nameOf(c)).contains(wanted),
                        );
                        final countries = [
                          ...matching.where((c) => c.code == ownCode),
                          ...matching.where((c) => c.code != ownCode),
                        ];

                        return ListView(
                          children: [
                            // Always offered, so the filter can be removed
                            // even if the list could not be loaded.
                            if (_filter.isEmpty)
                              _option(
                                '🌍',
                                context.l10n.wholeWorld,
                                isSelected: selected == null,
                                onTap: () => _select(null),
                              ),
                            if (all.isEmpty)
                              Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  context.l10n.countriesUnavailable,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            for (final country in countries)
                              _option(
                                country.flag,
                                _nameOf(country),
                                isSelected: selected == country,
                                onTap: () => _select(country),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _nameOf(Country country) =>
      context.countryName(country.code, country.name);

  static String _plain(String text) {
    var plain = text.toLowerCase();
    const accented = 'áéíóúüñ';
    const unaccented = 'aeiouun';
    for (var i = 0; i < accented.length; i++) {
      plain = plain.replaceAll(accented[i], unaccented[i]);
    }
    return plain;
  }

  Widget _option(
    String flag,
    String name, {
    required bool isSelected,
    required VoidCallback onTap,
  }) => ListTile(
    leading: Text(flag, style: const TextStyle(fontSize: 22)),
    title: Text(name, style: TextStyle(color: context.colors.textPrimary)),
    trailing: isSelected
        ? Icon(Icons.check, color: context.colors.primary)
        : null,
    onTap: onTap,
  );
}
