import 'dart:math' as math;

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/data/market_feed.dart';
import 'package:trading_app/features/market/data/mock_market_feed.dart';
import 'package:trading_app/features/market/data/stock_catalog.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/market/domain/quote_book.dart';

void main() {
  group('MockMarketFeed', () {
    MockMarketFeed feed({double rate = 2}) => MockMarketFeed(
      previousCloses: StockCatalog.referencePrices,
      config: FeedConfig(ticksPerSecondPerStock: rate),
      random: math.Random(42),
    );

    test('emits at the configured rate in packets', () {
      fakeAsync((async) {
        final f = feed(rate: 5); // 5 × 10 stocks = 50 ticks/s
        var ticks = 0;
        var packets = 0;
        final sub = f.ticks.listen((packet) {
          packets++;
          ticks += packet.length;
        });
        async.elapse(const Duration(seconds: 10));
        expect(ticks, inInclusiveRange(498, 500));
        // Packets are capped by the packet interval, not the tick rate.
        expect(packets, 200);
        sub.cancel();
        f.dispose();
      });
    });

    test('prices stay on the tick grid and inside the circuit band', () {
      fakeAsync((async) {
        final f = feed(rate: 20);
        final sub = f.ticks.listen((packet) {
          for (final tick in packet) {
            final close = StockCatalog.referencePrices[tick.symbol]!.paise;
            expect(tick.price.paise % FeedConstants.tickSizePaise, 0);
            expect(tick.price.paise, greaterThanOrEqualTo(close * 0.9));
            expect(tick.price.paise, lessThanOrEqualTo(close * 1.1));
          }
        });
        async.elapse(const Duration(seconds: 30));
        sub.cancel();
        f.dispose();
      });
    });

    test('runs only while listened to and not paused', () {
      fakeAsync((async) {
        final f = feed();
        var ticks = 0;
        async.elapse(const Duration(seconds: 1));
        final sub = f.ticks.listen((p) => ticks += p.length);
        f.updateConfig(f.config.copyWith(isPaused: true));
        async.elapse(const Duration(seconds: 1));
        expect(ticks, 0);
        f.updateConfig(f.config.copyWith(isPaused: false));
        async.elapse(const Duration(seconds: 1));
        expect(ticks, greaterThan(0));
        sub.cancel();
        f.dispose();
      });
    });
  });

  group('QuoteBook', () {
    final book = QuoteBook.initial(
      previousCloses: const {'A': Money(1000), 'B': Money(2000)},
      lastPrices: const {},
      at: DateTime(2026),
    );
    PriceTick tick(String s, int p) =>
        PriceTick(symbol: s, price: Money(p), timestamp: DateTime(2026));

    test('keeps identity of untouched quotes', () {
      final next = book.apply([tick('A', 1010)]);
      expect(next['A']!.ltp, const Money(1010));
      expect(next['A']!.tickDirection, 1);
      expect(identical(next['B'], book['B']), isTrue);
    });

    test('returns the same book when nothing moved', () {
      expect(identical(book.apply([tick('A', 1000)]), book), isTrue);
      expect(identical(book.apply([tick('UNKNOWN', 1)]), book), isTrue);
    });

    test("tracks today's open, high and low", () {
      final seeded = QuoteBook.initial(
        previousCloses: const {'A': Money(1000)},
        lastPrices: const {'A': Money(1010)},
        sessions: const {
          'A': [Money(1000), Money(1030), Money(990), Money(1010)],
        },
        at: DateTime(2026),
      );
      expect(seeded['A']!.open, const Money(1000));
      expect(seeded['A']!.high, const Money(1030));
      expect(seeded['A']!.low, const Money(990));

      final next = seeded.apply([tick('A', 1040), tick('A', 1000)]);
      expect(next['A']!.high, const Money(1040));
      expect(next['A']!.low, const Money(990));
      expect(next['A']!.open, const Money(1000));
    });

    test('last tick in a packet wins', () {
      final next = book.apply([tick('A', 1010), tick('A', 990)]);
      expect(next['A']!.ltp, const Money(990));
      expect(next['A']!.change, const Money(-10));
      expect(next['A']!.tickDirection, -1);
    });
  });
}
