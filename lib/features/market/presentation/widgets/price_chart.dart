import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/money/money.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/charts/price_line_painter.dart';
import '../../application/chart_providers.dart';
import '../../application/market_providers.dart';
import '../../domain/chart_range.dart';
import '../../domain/exchange.dart';
import '../../domain/quote.dart';

/// Copy and formatting per chart range.
extension ChartRangeUi on ChartRange {
  String get caption => switch (this) {
    ChartRange.day => AppStrings.rangeDay,
    ChartRange.week => AppStrings.rangeWeek,
    ChartRange.month => AppStrings.rangeMonth,
    ChartRange.year => AppStrings.rangeYear,
    ChartRange.fiveYears => AppStrings.rangeFiveYears,
  };

  String formatTime(DateTime time) => switch (this) {
    ChartRange.day => Formatters.time(time),
    ChartRange.week || ChartRange.month => Formatters.dayTime(time),
    ChartRange.year || ChartRange.fiveYears => Formatters.date(time),
  };

  /// Price the change over this range is measured from: the previous close
  /// for 1D (the day change), otherwise the first point of the range.
  Money baseline(Quote quote, int? firstPaise) =>
      this == ChartRange.day || firstPaise == null
      ? quote.previousClose
      : Money(firstPaise);
}

/// Live line chart of a symbol over [range].
///
/// The chart's history changes at most once per sample interval; the line's
/// tip follows every tick. Hover (mouse) or drag (touch) to read any point's
/// price and time. On 1D the dashed line is the previous close.
class PriceChart extends ConsumerStatefulWidget {
  const PriceChart({
    super.key,
    required this.symbol,
    this.range = ChartRange.day,
    this.exchange = Exchange.nse,
  });

  final String symbol;
  final ChartRange range;

  /// Prices are drawn at this exchange's level.
  final Exchange exchange;

  @override
  ConsumerState<PriceChart> createState() => _PriceChartState();
}

class _PriceChartState extends ConsumerState<PriceChart> {
  /// Scrubbed point (index into history + live tip), or null.
  int? _scrub;

  @override
  void didUpdateWidget(PriceChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.range != widget.range) _scrub = null;
  }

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
    final range = widget.range;
    final data = ref.watch(chartDataProvider((symbol, range)));
    final quote = ref.watch(exchangeQuoteProvider((symbol, widget.exchange)));
    final basis = widget.exchange.basisFor(symbol).paise;
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall!.tabular;

    final samples = data.samples;
    final ltp = quote.ltp;
    final count = samples.length + 1; // history + live tip
    final scrub = _scrub != null && _scrub! < count ? _scrub : null;

    // Range high / low: exact day range for 1D, otherwise the drawn points.
    var high = quote.high;
    var low = quote.low;
    if (!range.isIntraday) {
      high = low = ltp;
      for (final sample in samples) {
        final paise = sample + basis;
        if (paise > high.paise) high = Money(paise);
        if (paise < low.paise) low = Money(paise);
      }
    }
    final baseline = range.baseline(
      quote,
      samples.isEmpty ? null : samples.first + basis,
    );
    final color = palette.forSign((ltp - baseline).paise.sign);

    final String caption;
    if (scrub == null) {
      caption = range.caption;
    } else {
      final isTip = scrub == samples.length;
      final price = isTip ? ltp : Money(samples[scrub] + basis);
      final when = isTip
          ? AppStrings.now
          : range.formatTime(data.times.at(scrub));
      caption = '${Formatters.money(price)}  ·  $when';
    }

    return Semantics(
      label: AppStrings.chartSemantics(
        symbol,
        range.caption,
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
                          samples: samples,
                          tip: ltp.paise,
                          sampleOffset: basis,
                          reference: switch (data.reference) {
                            final reference? => reference + basis,
                            null => null,
                          },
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

/// `1D 1W 1M 1Y 5Y` selector under a chart.
class ChartRangeTabs extends StatelessWidget {
  const ChartRangeTabs({
    super.key,
    required this.selected,
    required this.onChanged,
    this.color,
  });

  final ChartRange selected;
  final ValueChanged<ChartRange> onChanged;

  /// Accent for the selected tab (defaults to the brand colour).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = color ?? palette.brand;
    final style = Theme.of(context).textTheme.labelMedium!;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final range in ChartRange.values)
          Semantics(
            button: true,
            selected: range == selected,
            label: range.caption,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              onTap: () => onChanged(range),
              child: AnimatedContainer(
                duration: AppDurations.short,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs + 2,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: range == selected ? accent : palette.divider,
                  ),
                  color: range == selected
                      ? accent.withValues(alpha: 0.12)
                      : null,
                ),
                child: ExcludeSemantics(
                  child: Text(
                    range.label,
                    style: style.copyWith(
                      color: range == selected ? accent : palette.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
