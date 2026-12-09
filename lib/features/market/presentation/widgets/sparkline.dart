import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_dimens.dart';
import '../../../../core/widgets/charts/price_line_painter.dart';
import '../../application/price_history_providers.dart';

/// Tiny trend line of a symbol's recent history.
///
/// Watches only the sampled series (one update per sample interval), not
/// ticks, and its row rebuilds it only when the day change flips sign, so
/// sparklines add no per-tick work even at stress tick rates. Decorative:
/// the row beside it already states the price and change in text.
class Sparkline extends ConsumerWidget {
  const Sparkline({super.key, required this.symbol, required this.color});

  final String symbol;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final series = ref.watch(priceSeriesProvider(symbol));
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: const Size(AppSizes.sparklineWidth, AppSizes.sparklineHeight),
          painter: PriceLinePainter(
            samples: series.paise,
            color: color,
            strokeWidth: AppSizes.sparkLine,
          ),
        ),
      ),
    );
  }
}
