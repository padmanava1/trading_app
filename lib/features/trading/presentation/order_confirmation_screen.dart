import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/info_row.dart';
import '../application/account_notifier.dart';
import 'order_ui.dart';

/// Receipt for an executed order. Reads the order by id from the account,
/// so it also works as the detail page from order history.
class OrderConfirmationScreen extends ConsumerWidget {
  const OrderConfirmationScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(
      accountProvider.select((account) => account.orderById(orderId)),
    );
    if (order == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.receipt_long_outlined,
          title: AppStrings.orderNotFound,
        ),
      );
    }

    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final sideColor = order.side.color(context);
    final realised = order.realisedPnl;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: AppStrings.done,
            icon: const Icon(Icons.close_rounded),
            onPressed: () => context.pop(),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSizes.maxContentWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: AppSizes.emptyStateIcon,
                  color: sideColor,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  AppStrings.orderExecuted,
                  style: textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${order.side.label} ${Formatters.quantity(order.quantity)}'
                  ' × ${order.symbol}',
                  style: textTheme.titleMedium!.copyWith(color: sideColor),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xl),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    child: Column(
                      children: [
                        InfoRow(
                          label: AppStrings.executedPrice,
                          value: Formatters.money(order.price),
                        ),
                        InfoRow(
                          label: AppStrings.exchange,
                          value: order.exchange.label,
                        ),
                        InfoRow(
                          label: AppStrings.quantity,
                          value: Formatters.quantity(order.quantity),
                        ),
                        InfoRow(
                          label: AppStrings.orderValue,
                          value: Formatters.money(order.value),
                          emphasize: true,
                        ),
                        if (realised != null)
                          InfoRow(
                            label: AppStrings.realisedPnl,
                            value: Formatters.signedMoney(realised),
                            valueColor: palette.forSign(realised.paise.sign),
                          ),
                        const Divider(height: AppSpacing.lg),
                        InfoRow(
                          label: AppStrings.walletBalance,
                          value: Formatters.money(order.cashAfter),
                        ),
                        InfoRow(
                          label: AppStrings.time,
                          value: Formatters.dateTime(order.placedAt),
                        ),
                        InfoRow(label: AppStrings.orderId, value: order.id),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                FilledButton(
                  onPressed: () => context.pop(),
                  child: const Text(AppStrings.done),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: () => context.go(AppRoutes.holdings),
                  child: const Text(AppStrings.viewHoldings),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
