import '../../../core/constants/app_constants.dart';
import '../../../core/money/money.dart';
import '../../../core/utils/stable_hash.dart';

/// Stock exchange a quote is shown for and an order is routed to.
enum Exchange {
  nse('NSE'),
  bse('BSE');

  const Exchange(this.label);

  final String label;

  static Exchange parse(String? value) =>
      values.firstWhere((e) => e.name == value, orElse: () => nse);

  /// Price difference from the feed's (NSE) price for [symbol].
  ///
  /// The mock market has one feed, so BSE is derived from it: a fixed,
  /// per-symbol spread of one or two ticks either way. That keeps the feed
  /// the single source of prices while letting the two exchanges differ
  /// the way real dual-listed stocks do.
  Money basisFor(String symbol) {
    if (this == nse) return Money.zero;
    const ticks = [-2, -1, 1, 2];
    final step = ticks[stableHash('bse/$symbol') % ticks.length];
    return Money(step * FeedConstants.tickSizePaise);
  }
}
