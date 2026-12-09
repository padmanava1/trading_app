import 'dart:math' as math;

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/application/price_history_providers.dart';
import 'package:trading_app/features/market/data/mock_market_feed.dart';
import 'package:trading_app/features/market/data/stock_catalog.dart';
import 'package:trading_app/features/market/domain/price_series.dart';

import '../../helpers/test_harness.dart';

void main() {
  group('PriceSeries', () {
    test('keeps the newest samples up to capacity', () {
      var series = PriceSeries.of(const [Money(100), Money(200)], capacity: 3);
      series = series.append(const Money(50)).append(const Money(400));
      expect(series.length, 3);
      expect([for (var i = 0; i < 3; i++) series[i].paise], [200, 50, 400]);
      expect(series.min, const Money(50));
      expect(series.max, const Money(400));
      expect(series.last, const Money(400));
    });

    test('trims an oversized seed to the newest samples', () {
      final series = PriceSeries.of([
        for (var i = 1; i <= 5; i++) Money(i),
      ], capacity: 2);
      expect(series.paise, [4, 5]);
    });
  });

  test('mock feed history ends at the first LTP and respects the grid', () {
    final feed = MockMarketFeed(
      previousCloses: StockCatalog.referencePrices,
      backfillSamples: 120,
      random: math.Random(7),
    );
    for (final symbol in StockCatalog.symbols) {
      final history = feed.history[symbol]!;
      final close = StockCatalog.referencePrices[symbol]!.paise;
      expect(history, hasLength(120));
      expect(history.last, feed.lastPrices[symbol]);
      for (final price in history) {
        expect(price.paise % FeedConstants.tickSizePaise, 0);
        expect(price.paise, inInclusiveRange(close * 0.9, close * 1.1));
      }
    }
    feed.dispose();
  });

  test('samples the live price once per interval, ticks in between', () {
    fakeAsync((async) {
      final h = createHarness();
      final sub = h.container.listen(priceSeriesProvider('TCS'), (_, _) {});
      expect(sub.read().paise, [300000]); // seeded with the current LTP

      // Ticks between samples don't touch the history…
      h.feed.emit({'TCS': 300500});
      h.feed.emit({'TCS': 301000});
      expect(sub.read().length, 1);

      // …the next sample records the latest price.
      async.elapse(FeedConstants.historySampleInterval);
      expect(sub.read().paise, [300000, 301000]);

      async.elapse(FeedConstants.historySampleInterval * 3);
      expect(sub.read().length, 5);

      h.container.dispose();
    });
  });
}
