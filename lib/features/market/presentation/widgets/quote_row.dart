import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/flash_on_change.dart';
import '../../../../core/widgets/price_change_text.dart';
import '../../application/market_providers.dart';
import '../../data/stock_catalog.dart';
import 'sparkline.dart';

/// One dense, fixed-height row: symbol + name | LTP + day change.
///
/// Watches only its own symbol's quote, so ticks for other symbols never
/// rebuild it. Used by both the market overview and watchlists.
class QuoteRow extends ConsumerWidget {
  const QuoteRow({
    super.key,
    required this.symbol,
    this.onTap,
    this.leading,
    this.trailing,
    this.showSparkline = false,
  });

  final String symbol;
  final VoidCallback? onTap;
  final Widget? leading;
  final Widget? trailing;

  /// Shows a recent-trend sparkline between the name and the price.
  final bool showSparkline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quote = ref.watch(quoteProvider(symbol));
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final name = StockCatalog.bySymbol(symbol)?.name ?? '';
    final trendColor = palette.forSign(quote.change.paise.sign);

    return Material(
      color: palette.background,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: AppSizes.quoteRowExtent,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: palette.divider)),
          ),
          padding: EdgeInsets.only(
            left: leading == null ? AppSpacing.lg : AppSpacing.xs,
            right: trailing == null ? AppSpacing.sm : AppSpacing.xs,
          ),
          child: Row(
            children: [
              ?leading,
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(symbol, style: textTheme.titleSmall, maxLines: 1),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      name,
                      style: textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (showSparkline) ...[
                const SizedBox(width: AppSpacing.sm),
                Sparkline(symbol: symbol, color: trendColor),
                const SizedBox(width: AppSpacing.xs),
              ],
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: AppSizes.quoteValueMinWidth,
                ),
                child: FlashOnChange(
                  value: quote.ltp,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          Formatters.price(quote.ltp),
                          style: textTheme.titleSmall!.tabular.copyWith(
                            color: trendColor,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        PriceChangeText(
                          change: quote.change,
                          percent: quote.changePercent,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
