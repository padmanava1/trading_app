import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../trading/application/account_notifier.dart';
import '../../application/holdings_providers.dart';

/// Aggregate invested / current / P&L header, plus wallet balance.
class PortfolioSummaryCard extends ConsumerWidget {
  const PortfolioSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(portfolioSummaryProvider);
    final cash = ref.watch(accountProvider.select((a) => a.cash));
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final pnlColor = palette.forSign(summary.pnl.paise.sign);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _Metric(
                    label: AppStrings.invested,
                    value: Formatters.money(summary.invested),
                  ),
                ),
                Expanded(
                  child: _Metric(
                    label: AppStrings.currentValue,
                    value: Formatters.money(summary.currentValue),
                    alignEnd: true,
                  ),
                ),
              ],
            ),
            const Divider(height: AppSpacing.xl),
            Row(
              children: [
                Text(AppStrings.totalPnl, style: textTheme.bodyMedium),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    '${Formatters.signedMoney(summary.pnl)} '
                    '(${Formatters.signedPercent(summary.pnlPercent)})',
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium!.tabular.copyWith(
                      color: pnlColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Text(AppStrings.walletBalance, style: textTheme.bodySmall),
                const Spacer(),
                Text(
                  Formatters.money(cash),
                  style: textTheme.bodySmall!.tabular.copyWith(
                    color: palette.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(label, style: textTheme.bodySmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleMedium!.tabular,
        ),
      ],
    );
  }
}
