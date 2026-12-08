import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../application/watchlists_notifier.dart';

/// Horizontal chip strip to switch between watchlists, plus a "new" chip.
class WatchlistTabs extends ConsumerWidget {
  const WatchlistTabs({super.key, required this.onCreate});

  final VoidCallback onCreate;

  static const double height = 48;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(watchlistsProvider);
    final selectedId = state.selected?.id;
    final notifier = ref.read(watchlistsProvider.notifier);
    return SizedBox(
      height: height,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        children: [
          for (final list in state.watchlists) ...[
            ChoiceChip(
              key: ValueKey(list.id),
              label: Text(list.name),
              selected: list.id == selectedId,
              onSelected: (_) => notifier.select(list.id),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          if (state.canCreate)
            ActionChip(
              avatar: const Icon(Icons.add, size: AppSizes.iconSm),
              label: const Text(AppStrings.newWatchlist),
              onPressed: onCreate,
            ),
        ],
      ),
    );
  }
}
