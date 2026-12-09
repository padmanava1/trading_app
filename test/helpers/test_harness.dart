import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/market/application/market_providers.dart';
import 'package:trading_app/features/market/data/market_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';

/// Market feed driven manually by tests.
class FakeMarketFeed implements MarketFeed {
  FakeMarketFeed(this.previousCloses) : _last = Map.of(previousCloses);

  @override
  final Map<String, Money> previousCloses;
  final Map<String, Money> _last;
  final StreamController<List<PriceTick>> _controller =
      StreamController.broadcast(sync: true);

  @override
  FeedConfig config = const FeedConfig();

  @override
  Map<String, Money> get lastPrices => Map.unmodifiable(_last);

  @override
  Map<String, List<Money>> get history => const {};

  @override
  Stream<List<PriceTick>> get ticks => _controller.stream;

  @override
  void updateConfig(FeedConfig config) => this.config = config;

  /// Emits one packet setting each symbol's price (in paise).
  void emit(Map<String, int> prices) {
    final now = DateTime(2026);
    _controller.add([
      for (final MapEntry(key: symbol, value: paise) in prices.entries)
        PriceTick(symbol: symbol, price: Money(paise), timestamp: now),
    ]);
    prices.forEach((symbol, paise) => _last[symbol] = Money(paise));
  }

  @override
  Future<void> dispose() => _controller.close();
}

const Map<String, Money> testPrices = {
  'RELIANCE': Money(100000), // ₹1,000.00
  'TCS': Money(300000), // ₹3,000.00
  'INFY': Money(150000), // ₹1,500.00
};

/// A container wired to an in-memory store and a fake feed, with the quote
/// book kept hot as it is in the app.
({
  ProviderContainer container,
  FakeMarketFeed feed,
  InMemoryKeyValueStore store,
})
createHarness({
  InMemoryKeyValueStore? store,
  Map<String, Money> prices = testPrices,
}) {
  final feed = FakeMarketFeed(prices);
  final kv = store ?? InMemoryKeyValueStore();
  final container = ProviderContainer(
    overrides: [
      keyValueStoreProvider.overrideWithValue(kv),
      marketFeedProvider.overrideWithValue(feed),
    ],
  );
  container.listen(quoteBookProvider, (_, _) {});
  return (container: container, feed: feed, store: kv);
}
