import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/price_series.dart';
import 'market_providers.dart';

/// Today's sampled prices for every symbol, plus when the newest sample
/// was taken (sample `i` is `interval × (length − 1 − i)` before that).
@immutable
final class SessionHistory {
  SessionHistory({
    required Map<String, PriceSeries> series,
    required this.lastSampleAt,
  }) : series = Map.unmodifiable(series);

  final Map<String, PriceSeries> series;
  final DateTime lastSampleAt;
}

/// Today's session history (the 1D chart), sampled from the quote book.
///
/// Sampling runs on its own fixed clock ([FeedConstants.historySampleInterval])
/// rather than per tick, so chart work stays constant at any tick rate. It
/// keeps sampling while the feed is paused: a flat line is the truth, and it
/// keeps sample index ↔ time exact for the chart's scrubber.
///
/// Seeded from the feed's own backfill, so the feed stays the single source
/// of every price the app shows.
final sessionHistoryProvider =
    NotifierProvider<SessionHistoryNotifier, SessionHistory>(
      SessionHistoryNotifier.new,
    );

class SessionHistoryNotifier extends Notifier<SessionHistory> {
  @override
  SessionHistory build() {
    final feed = ref.watch(marketFeedProvider);
    final timer = Timer.periodic(
      FeedConstants.historySampleInterval,
      (_) => _sample(),
    );
    ref.onDispose(timer.cancel);

    final book = ref.read(quoteBookProvider);
    return SessionHistory(
      lastSampleAt: DateTime.now(),
      series: {
        for (final symbol in book.symbols)
          symbol: PriceSeries.of(switch (feed.history[symbol]) {
            final past? when past.isNotEmpty => past,
            _ => [book.require(symbol).ltp],
          }, capacity: FeedConstants.historyLength),
      },
    );
  }

  void _sample() {
    final book = ref.read(quoteBookProvider);
    state = SessionHistory(
      lastSampleAt: DateTime.now(),
      series: {
        for (final MapEntry(key: symbol, value: series)
            in state.series.entries)
          symbol: series.append(book.require(symbol).ltp),
      },
    );
  }
}

/// Today's history of one symbol. Changes once per sample interval.
final priceSeriesProvider = Provider.family<PriceSeries, String>(
  (ref, symbol) => ref.watch(
    sessionHistoryProvider.select((history) => history.series[symbol]!),
  ),
);
