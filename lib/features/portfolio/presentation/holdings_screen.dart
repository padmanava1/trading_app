import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/empty_state.dart';
import '../../trading/domain/order.dart';
import '../application/holdings_providers.dart';
import '../domain/holding_valuation.dart';
import 'widgets/allocation_card.dart';
import 'widgets/holding_row.dart';
import 'widgets/portfolio_summary_card.dart';

class HoldingsScreen extends ConsumerWidget {
  const HoldingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isEmpty = ref.watch(heldSymbolsProvider.select((s) => s.isEmpty));
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.navHoldings),
        actions: [if (!isEmpty) const _SortMenu()],
      ),
      body: isEmpty
          ? const EmptyState(
              icon: Icons.pie_chart_outline_rounded,
              title: AppStrings.emptyHoldingsTitle,
              message: AppStrings.emptyHoldingsMessage,
            )
          : const CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  sliver: SliverToBoxAdapter(child: PortfolioSummaryCard()),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  sliver: SliverToBoxAdapter(child: AllocationCard()),
                ),
                _HoldingsList(),
              ],
            ),
    );
  }
}

/// Rebuilds only when the *order* of rows changes; rows update themselves.
class _HoldingsList extends ConsumerWidget {
  const _HoldingsList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(sortedHoldingsProvider);
    return SliverFixedExtentList(
      itemExtent: AppSizes.holdingRowExtent,
      delegate: SliverChildBuilderDelegate(
        childCount: order.length,
        // Lets moved rows keep their element/state (e.g. a running flash)
        // when the sort order changes.
        findChildIndexCallback: (key) {
          final index = order.symbols.indexOf((key as ValueKey<String>).value);
          return index < 0 ? null : index;
        },
        (context, index) {
          final symbol = order[index];
          return HoldingRow(
            key: ValueKey(symbol),
            symbol: symbol,
            onTap: () =>
                context.push(AppRoutes.ticket(symbol, side: OrderSide.sell)),
          );
        },
      ),
    );
  }
}

class _SortMenu extends ConsumerWidget {
  const _SortMenu();

  static String _label(HoldingsSortField field) => switch (field) {
    HoldingsSortField.pnl => AppStrings.sortPnl,
    HoldingsSortField.symbol => AppStrings.sortSymbol,
    HoldingsSortField.currentValue => AppStrings.sortCurrentValue,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sort = ref.watch(holdingsSortProvider);
    final palette = context.palette;
    return PopupMenuButton<HoldingsSortField>(
      tooltip: AppStrings.sortBy,
      icon: const Icon(Icons.sort_rounded),
      onSelected: ref.read(holdingsSortProvider.notifier).select,
      itemBuilder: (_) => [
        for (final field in HoldingsSortField.values)
          PopupMenuItem(
            value: field,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _label(field),
                    style: TextStyle(
                      color: field == sort.field ? palette.brand : null,
                    ),
                  ),
                ),
                if (field == sort.field)
                  Icon(
                    sort.descending
                        ? Icons.arrow_downward_rounded
                        : Icons.arrow_upward_rounded,
                    size: AppSizes.iconSm,
                    color: palette.brand,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
