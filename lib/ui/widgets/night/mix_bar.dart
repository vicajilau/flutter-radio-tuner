import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/night_provider.dart';
import '../../../providers/saved_mixes_provider.dart';
import '../../extensions/context_l10n.dart';
import '../common/sheet_handle.dart';
import '../common/surface_card.dart';

/// The row of mixes to start with one touch, and the button to save what is
/// playing as a new one.
class MixBar extends ConsumerWidget {
  const MixBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final night = ref.watch(nightProvider);
    final notifier = ref.read(nightProvider.notifier);
    final mixes = ref.watch(savedMixListProvider);
    final l10n = context.l10n;
    final isSaved = mixes.any(night.isPlayingMix);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          if (night.sounds.isEmpty && night.lastMix.isNotEmpty)
            _Pill(
              icon: Icons.replay_rounded,
              label: l10n.lastMix,
              onTap: notifier.playLastMix,
            ),
          for (final mix in mixes)
            _Pill(
              label: [
                mix.name.isEmpty ? l10n.mixNumber(mix.number) : mix.name,
                mix.timer == Duration.zero ? '∞' : '${mix.timer.inMinutes} min',
              ].join(' · '),
              isSelected: night.isPlayingMix(mix),
              onTap: () => notifier.playMix(mix),
              onOptions: () => _showOptions(context, mix),
            ),
          if (night.sounds.isNotEmpty && !isSaved)
            _Pill(
              icon: Icons.add_rounded,
              label: l10n.saveMix,
              onTap: () => ref
                  .read(savedMixListProvider.notifier)
                  .add(night.heard, timer: night.timer),
            ),
        ],
      ),
    );
  }

  void _showOptions(BuildContext context, SavedMix mix) => unawaited(
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _MixOptions(mix: mix),
    ),
  );
}

/// A mix, or an action on them. With options, they open with a long press, or
/// with the dots of the one that is playing.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.onTap,
    this.icon,
    this.isSelected = false,
    this.onOptions,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback? onOptions;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? const Color(0xFF080E20) : Colors.white;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Material(
        color: isSelected ? Colors.white : const Color(0xB3080E20),
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onOptions,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(color: color, fontWeight: FontWeight.w600),
                ),
                if (isSelected && onOptions != null)
                  Semantics(
                    button: true,
                    label: context.l10n.mixOptions,
                    child: GestureDetector(
                      onTap: onOptions,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Icon(
                          Icons.more_vert_rounded,
                          size: 18,
                          color: color,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet to rename, overwrite or delete a mix.
class _MixOptions extends ConsumerWidget {
  const _MixOptions({required this.mix});

  final SavedMix mix;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final night = ref.watch(nightProvider);
    final mixes = ref.read(savedMixListProvider.notifier);
    final l10n = context.l10n;

    Widget option(IconData icon, String label, VoidCallback onTap) => ListTile(
      leading: Icon(icon, color: context.colors.textSecondary),
      title: Text(label, style: TextStyle(color: context.colors.textPrimary)),
      onTap: onTap,
    );

    return SurfaceCard(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 24),
      // The tiles draw their ink on it.
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            const SizedBox(height: 8),
            option(Icons.edit_rounded, l10n.renameMix, () async {
              final name = await showDialog<String>(
                context: context,
                builder: (context) => _NameDialog(name: mix.name),
              );
              if (!context.mounted) return;
              if (name != null) mixes.rename(mix.number, name);
              Navigator.pop(context);
            }),
            if (night.sounds.isNotEmpty && !night.isPlayingMix(mix))
              option(Icons.save_rounded, l10n.replaceMix, () {
                mixes.replace(mix.number, night.heard, timer: night.timer);
                Navigator.pop(context);
              }),
            option(Icons.delete_outline_rounded, l10n.deleteMix, () {
              mixes.delete(mix.number);
              Navigator.pop(context);
            }),
          ],
        ),
      ),
    );
  }
}

/// Asks for the name of a mix. An empty one goes back to its number.
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.name});

  final String name;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.name,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(context, _controller.text.trim());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.renameMix),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 24,
        textCapitalization: TextCapitalization.sentences,
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        TextButton(onPressed: _submit, child: Text(context.l10n.save)),
      ],
    );
  }
}
