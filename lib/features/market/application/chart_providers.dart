import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/money/money.dart';
import '../data/mock_price_history.dart';
import '../domain/chart_data.dart';
import '../domain/chart_range.dart';
import 'market_providers.dart';
import 'price_history_providers.dart';

/// Daily closes for the longest chart range, ending at the feed's previous
/// close on the last trading day. Generated once per symbol and cached.
final dailyHistoryProvider = Provider.family<DailyHistory, String>((
  ref,
  symbol,
) {
  final feed = ref.watch(marketFeedProvider);
  return MockPriceHistory.daily(
    symbol: symbol,
    lastClose: feed.previousCloses[symbol]!,
    lastDate: MockPriceHistory.previousTradingDay(DateTime.now()),
    days: ChartRange.maxTradingDays,
  );
});

typedef ChartKey = (String symbol, ChartRange range);

/// Points for one symbol's chart over [ChartRange]. 1D follows today's
/// sampled session (updates every sample); longer ranges are fixed history
/// and computed once. The live price is not included (see [ChartData]).
final chartDataProvider = Provider.family<ChartData, ChartKey>((ref, key) {
  final (symbol, range) = key;

  if (range.isIntraday) {
    final series = ref.watch(priceSeriesProvider(symbol));
    final lastSampleAt = ref.watch(
      sessionHistoryProvider.select((h) => h.lastSampleAt),
    );
    final previousClose = ref.watch(
      quoteProvider(symbol).select((q) => q.previousClose),
    );
    return ChartData(
      range: range,
      samples: series.paise,
      times: EvenTimeAxis(
        last: lastSampleAt,
        step: FeedConstants.historySampleInterval,
        length: series.length,
      ),
      reference: previousClose.paise,
    );
  }

  final history = ref.watch(dailyHistoryProvider(symbol));
  if (range.isBridged) {
    final path = MockPriceHistory.intraday(
      symbol: symbol,
      history: history,
      days: range.tradingDays,
      pointsPerDay: range.pointsPerDay,
    );
    return ChartData(
      range: range,
      samples: path.prices,
      times: ListTimeAxis(path.times),
    );
  }

  // Daily closes, thinned by `stride` counting back from the latest close.
  final indices = [
    for (
      var i = history.length - 1;
      i >= history.length - 1 - range.tradingDays;
      i -= range.stride
    )
      i,
  ].reversed.toList();
  return ChartData(
    range: range,
    samples: Int32List.fromList([for (final i in indices) history.closes[i]]),
    times: ListTimeAxis([for (final i in indices) history.dates[i]]),
  );
});

/// Lowest and highest close of the past 52 weeks, before today. Merge with
/// today's live range for the full 52-week range.
final yearRangeProvider = Provider.family<({Money low, Money high}), String>((
  ref,
  symbol,
) {
  final history = ref.watch(dailyHistoryProvider(symbol));
  final from = history.length - ChartRange.year.tradingDays;
  var low = history.closes[from];
  var high = low;
  for (var i = from; i < history.length; i++) {
    final close = history.closes[i];
    if (close < low) low = close;
    if (close > high) high = close;
  }
  return (low: Money(low), high: Money(high));
});
