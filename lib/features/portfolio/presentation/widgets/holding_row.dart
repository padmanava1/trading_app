import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/flash_on_change.dart';
import '../../application/holdings_providers.dart';

/// Dense three-line holding row:
///
///     Qty. 10 · Avg. 2,450.30                     +2.15%
///     RELIANCE                                +1,234.50
///     Cur. 25,737.50                     LTP 2,573.75
///
/// Watches only its own valuation, so it rebuilds only when its LTP (or its
/// position) changes.
class HoldingRow extends ConsumerWidget {
  const HoldingRow({super.key, required this.symbol, this.onTap});

  final String symbol;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final valuation = ref.watch(holdingValuationProvider(symbol));
    if (valuation == null) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final pnlColor = palette.forSign(valuation.pnl.paise.sign);
    final muted = textTheme.bodySmall!.tabular;

    return Material(
      color: palette.background,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: AppSizes.holdingRowExtent,
          padding: AppSpacing.screenH,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: palette.divider)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _Line(
                left: Text(
                  '${AppStrings.qty} ${Formatters.quantity(valuation.quantity)}'
                  '  ·  ${AppStrings.avg} '
                  '${Formatters.price(valuation.averageCost)}',
                  style: muted,
                ),
                right: Text(
                  Formatters.signedPercent(valuation.pnlPercent),
                  style: muted.copyWith(color: pnlColor),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              _Line(
                left: Text(symbol, style: textTheme.titleSmall),
                right: Text(
                  Formatters.signedMoney(valuation.pnl, symbol: false),
                  style: textTheme.titleSmall!.tabular.copyWith(
                    color: pnlColor,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              _Line(
                left: Text(
                  '${AppStrings.cur} ${Formatters.price(valuation.currentValue)}',
                  style: muted,
                ),
                // Shift right by the flash padding so the text stays flush
                // with the column edge while the highlight bleeds outward.
                right: Transform.translate(
                  offset: const Offset(AppSpacing.xs, 0),
                  child: FlashOnChange(
                    value: valuation.ltp,
                    borderRadius: BorderRadius.circular(AppRadius.sm / 2),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      child: Text(
                        '${AppStrings.ltp} ${Formatters.price(valuation.ltp)}',
                        style: muted,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: left),
        const SizedBox(width: AppSpacing.sm),
        right,
      ],
    );
  }
}
