import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../data/market_feed.dart';
import '../data/mock_market_feed.dart';
import '../data/stock_catalog.dart';
import '../domain/exchange.dart';
import '../domain/quote.dart';
import '../domain/quote_book.dart';

/// Debug-tunable feed settings. The feed reacts to changes via `ref.listen`.
final feedConfigProvider = NotifierProvider<FeedConfigNotifier, FeedConfig>(
  FeedConfigNotifier.new,
);

class FeedConfigNotifier extends Notifier<FeedConfig> {
  @override
  FeedConfig build() => const FeedConfig();

  void setTickRate(double ticksPerSecondPerStock) {
    state = state.copyWith(
      ticksPerSecondPerStock: ticksPerSecondPerStock.clamp(
        FeedConstants.minTicksPerSecondPerStock,
        FeedConstants.maxTicksPerSecondPerStock,
      ),
    );
  }

  void togglePaused() => state = state.copyWith(isPaused: !state.isPaused);
}

/// The one and only market-data feed for the whole app.
final marketFeedProvider = Provider<MarketFeed>((ref) {
  final feed = MockMarketFeed(
    previousCloses: StockCatalog.referencePrices,
    config: ref.read(feedConfigProvider),
    backfillSamples: FeedConstants.sessionBackfillSamples,
  );
  ref.listen(feedConfigProvider, (_, next) => feed.updateConfig(next));
  ref.onDispose(() => unawaited(feed.dispose()));
  return feed;
});

/// Latest quote for every symbol, updated once per feed packet.
///
/// Kept alive for the app's lifetime and always subscribed, so any screen
/// that (re)appears reads current prices, never ones from when it was left.
final quoteBookProvider = NotifierProvider<QuoteBookNotifier, QuoteBook>(
  QuoteBookNotifier.new,
);

class QuoteBookNotifier extends Notifier<QuoteBook> {
  @override
  QuoteBook build() {
    final feed = ref.watch(marketFeedProvider);
    final subscription = feed.ticks.listen(
      _onPacket,
      onError: (Object error, StackTrace stack) {
        // Keep serving the last good prices; a real feed would reconnect here.
        debugPrint('Market feed error: $error\n$stack');
      },
    );
    ref.onDispose(subscription.cancel);
    return QuoteBook.initial(
      previousCloses: feed.previousCloses,
      lastPrices: feed.lastPrices,
      sessions: feed.history,
      at: DateTime.now(),
    );
  }

  void _onPacket(List<PriceTick> packet) {
    final next = state.apply(packet);
    if (!identical(next, state)) state = next;
  }
}

/// Live quote of one symbol. Widgets watch this, so a tick for RELIANCE only
/// rebuilds RELIANCE cells — the `select` filters out every other change.
final quoteProvider = Provider.family<Quote, String>(
  (ref, symbol) =>
      ref.watch(quoteBookProvider.select((book) => book.require(symbol))),
);

/// Live quote of one symbol on one exchange (NSE is the feed's own quote;
/// BSE is derived from it, see [Exchange.basisFor]).
final exchangeQuoteProvider = Provider.family<Quote, (String, Exchange)>((
  ref,
  key,
) {
  final (symbol, exchange) = key;
  return ref.watch(quoteProvider(symbol)).shiftedBy(exchange.basisFor(symbol));
});
