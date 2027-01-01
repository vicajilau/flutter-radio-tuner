import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../providers/browser_provider.dart';
import '../../extensions/context_l10n.dart';

/// The end of the station list. The list builds it as it comes near, which is
/// when the next stations are asked for.
class NextPageFooter extends ConsumerStatefulWidget {
  const NextPageFooter({super.key});

  @override
  ConsumerState<NextPageFooter> createState() => _NextPageFooterState();
}

class _NextPageFooterState extends ConsumerState<NextPageFooter> {
  @override
  void initState() {
    super.initState();
    // The state cannot change while the list is being built. A failed page
    // waits for the button instead.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(browserProvider).nextPage == NextPage.ready) {
        _loadMore();
      }
    });
  }

  void _loadMore() => unawaited(ref.read(browserProvider.notifier).loadMore());

  @override
  Widget build(BuildContext context) {
    final nextPage = ref.watch(browserProvider.select((s) => s.nextPage));
    final style = TextStyle(color: context.colors.textMuted, fontSize: 13);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: switch (nextPage) {
        NextPage.ready || NextPage.loading => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: context.colors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(context.l10n.loadingMoreStations, style: style),
            ),
          ],
        ),
        NextPage.failed => Column(
          children: [
            Text(
              context.l10n.loadMoreFailed,
              textAlign: TextAlign.center,
              style: style,
            ),
            TextButton.icon(
              onPressed: _loadMore,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(context.l10n.retry),
            ),
          ],
        ),
        NextPage.none => Text(
          context.l10n.noMoreStations,
          textAlign: TextAlign.center,
          style: style,
        ),
      },
    );
  }
}
