import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/price_series.dart';
import 'market_providers.dart';

/// Recent price history for every symbol, sampled from the quote book.
///
/// Sampling runs on its own fixed clock ([FeedConstants.historySampleInterval])
/// rather than per tick, so chart work stays constant at any tick rate. It
/// keeps sampling while the feed is paused: a flat line is the truth, and it
/// keeps sample index ↔ time exact for the chart's scrubber.
///
/// Seeded from the feed's own history, so the feed stays the single source
/// of every price the app shows.
final priceHistoryProvider =
    NotifierProvider<PriceHistoryNotifier, Map<String, PriceSeries>>(
      PriceHistoryNotifier.new,
    );

class PriceHistoryNotifier extends Notifier<Map<String, PriceSeries>> {
  @override
  Map<String, PriceSeries> build() {
    final feed = ref.watch(marketFeedProvider);
    final timer = Timer.periodic(
      FeedConstants.historySampleInterval,
      (_) => _sample(),
    );
    ref.onDispose(timer.cancel);

    final book = ref.read(quoteBookProvider);
    return Map.unmodifiable({
      for (final symbol in book.symbols)
        symbol: PriceSeries.of(switch (feed.history[symbol]) {
          final past? when past.isNotEmpty => past,
          _ => [book.require(symbol).ltp],
        }, capacity: FeedConstants.historyLength),
    });
  }

  void _sample() {
    final book = ref.read(quoteBookProvider);
    state = Map.unmodifiable({
      for (final MapEntry(key: symbol, value: series) in state.entries)
        symbol: series.append(book.require(symbol).ltp),
    });
  }
}

/// History of one symbol. Changes once per sample interval.
final priceSeriesProvider = Provider.family<PriceSeries, String>(
  (ref, symbol) =>
      ref.watch(priceHistoryProvider.select((history) => history[symbol]!)),
);
