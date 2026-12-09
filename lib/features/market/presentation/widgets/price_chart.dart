import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/charts/price_line_painter.dart';
import '../../application/market_providers.dart';
import '../../application/price_history_providers.dart';

/// Live line chart of a symbol's last few minutes.
///
/// The sampled history changes once a second; the line's tip follows every
/// tick. Hover (mouse) or drag (touch) to read any point's price and age.
/// The dashed line is the previous close, shown when it's within range.
class PriceChart extends ConsumerStatefulWidget {
  const PriceChart({super.key, required this.symbol});

  final String symbol;

  @override
  ConsumerState<PriceChart> createState() => _PriceChartState();
}

class _PriceChartState extends ConsumerState<PriceChart> {
  /// Scrubbed point (index into history + live tip), or null.
  int? _scrub;

  void _scrubTo(double dx, double width, int count) {
    final index = PriceLinePainter.indexAt(dx, count, width);
    if (index != _scrub) setState(() => _scrub = index);
  }

  void _endScrub() {
    if (_scrub != null) setState(() => _scrub = null);
  }

  @override
  Widget build(BuildContext context) {
    final symbol = widget.symbol;
    final series = ref.watch(priceSeriesProvider(symbol));
    final quote = ref.watch(quoteProvider(symbol));
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall!.tabular;

    final ltp = quote.ltp;
    final count = series.length + 1; // history + live tip
    final high = series.max > ltp ? series.max : ltp;
    final low = series.min < ltp ? series.min : ltp;
    final color = palette.forSign(quote.change.paise.sign);
    final scrub = _scrub != null && _scrub! < count ? _scrub : null;

    final String caption;
    if (scrub == null) {
      caption = AppStrings.chartWindow;
    } else {
      final price = scrub < series.length ? series[scrub] : ltp;
      final age = FeedConstants.historySampleInterval * (count - 1 - scrub);
      caption =
          '${Formatters.money(price)}  ·  '
          '${age == Duration.zero ? AppStrings.now : AppStrings.ago(Formatters.shortDuration(age))}';
    }

    return Semantics(
      label: AppStrings.chartSemantics(
        symbol,
        Formatters.money(high),
        Formatters.money(low),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  caption,
                  style: scrub == null
                      ? muted
                      : muted.copyWith(color: palette.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${AppStrings.chartHigh} ${Formatters.price(high)}'
                '   ${AppStrings.chartLow} ${Formatters.price(low)}',
                style: muted,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: AppSizes.priceChartHeight,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return MouseRegion(
                  onHover: (e) => _scrubTo(e.localPosition.dx, width, count),
                  onExit: (_) => _endScrub(),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (d) =>
                        _scrubTo(d.localPosition.dx, width, count),
                    onHorizontalDragUpdate: (d) =>
                        _scrubTo(d.localPosition.dx, width, count),
                    onHorizontalDragEnd: (_) => _endScrub(),
                    onHorizontalDragCancel: _endScrub,
                    child: RepaintBoundary(
                      child: CustomPaint(
                        size: Size(width, AppSizes.priceChartHeight),
                        painter: PriceLinePainter(
                          samples: series.paise,
                          tip: ltp.paise,
                          reference: quote.previousClose.paise,
                          referenceColor: palette.textTertiary,
                          color: color,
                          strokeWidth: AppSizes.chartLine,
                          fill: true,
                          markerIndex: scrub ?? count - 1,
                          markerRingColor: palette.background,
                          markerLineColor: scrub == null
                              ? null
                              : palette.textTertiary,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
