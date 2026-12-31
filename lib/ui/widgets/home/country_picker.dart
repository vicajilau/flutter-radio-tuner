import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/country.dart';
import '../../../models/country_search.dart';
import '../../../providers/browser_provider.dart';
import '../../../providers/countries_provider.dart';
import '../../extensions/context_l10n.dart';
import '../../extensions/country_l10n.dart';
import '../common/sheet_handle.dart';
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
  String _filter = '';

  void _select(Country? country) {
    ref.read(browserProvider.notifier).selectCountry(country);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(browserProvider.select((s) => s.country));

    return SurfaceCard(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      padding: const EdgeInsets.only(top: 16),
      // The tiles paint their ripples on the closest material.
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.7,
            child: Column(
              children: [
                const SheetHandle(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: TextField(
                    onChanged: (value) =>
                        setState(() => _filter = value.trim()),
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
                  child: switch (ref.watch(countriesProvider)) {
                    AsyncLoading() => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    final result => _list(
                      result.value ?? const [],
                      selected: selected,
                    ),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _list(List<Country> all, {required Country? selected}) {
    final countries = searchCountries(
      all,
      query: _filter,
      nameOf: _nameOf,
      // The country of the device is listed first.
      ownCode: PlatformDispatcher.instance.locale.countryCode,
    );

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
  }

  String _nameOf(Country country) =>
      context.countryName(country.code, country.name);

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
