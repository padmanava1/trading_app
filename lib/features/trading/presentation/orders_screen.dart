import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../application/account_notifier.dart';
import '../domain/order.dart';
import 'order_ui.dart';

/// Executed order history, newest first. Doesn't depend on live prices, so
/// it never rebuilds on ticks.
class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(accountProvider.select((a) => a.orders));
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.ordersTitle)),
      body: orders.isEmpty
          ? const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: AppStrings.emptyOrdersTitle,
              message: AppStrings.emptyOrdersMessage,
            )
          : ListView.builder(
              itemCount: orders.length,
              itemExtent: AppSizes.orderRowExtent,
              itemBuilder: (context, index) => _OrderRow(
                key: ValueKey(orders[index].id),
                order: orders[index],
              ),
            ),
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({super.key, required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final sideColor = order.side.color(context);
    return InkWell(
      onTap: () => context.push(AppRoutes.confirmation(order.id)),
      child: Container(
        padding: AppSpacing.screenH,
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: palette.divider)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              decoration: BoxDecoration(
                color: sideColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(
                order.side.label.toUpperCase(),
                textAlign: TextAlign.center,
                style: textTheme.labelSmall!.copyWith(color: sideColor),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(order.symbol, style: textTheme.titleSmall),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    '${Formatters.quantity(order.quantity)} @ '
                    '${Formatters.price(order.price)}  ·  '
                    '${order.exchange.label}',
                    style: textTheme.bodySmall!.tabular,
                  ),
                ],
              ),
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Formatters.money(order.value),
                  style: textTheme.titleSmall!.tabular,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  Formatters.compactDateTime(order.placedAt),
                  style: textTheme.bodySmall!.tabular,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
