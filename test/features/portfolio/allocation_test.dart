import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/portfolio/application/holdings_providers.dart';
import 'package:trading_app/features/portfolio/domain/allocation.dart';
import 'package:trading_app/features/trading/application/account_notifier.dart';
import 'package:trading_app/features/trading/domain/order.dart';

import '../../helpers/test_harness.dart';

void main() {
  List<({String symbol, Money value})> positions(Map<String, int> paise) => [
    for (final MapEntry(:key, :value) in paise.entries)
      (symbol: key, value: Money(value)),
  ];

  group('Allocation.of', () {
    test('shares always add up to exactly 100.0%', () {
      final allocation = Allocation.of(
        positions({'A': 1, 'B': 1, 'C': 1}),
        maxNamed: 5,
      );
      expect([for (final s in allocation.slices) s.permille], [334, 333, 333]);
    });

    test('folds positions past the named limit into Other', () {
      final allocation = Allocation.of(
        positions({'A': 400, 'B': 300, 'C': 200, 'D': 100}),
        maxNamed: 2,
      );
      expect([for (final s in allocation.slices) s.symbol], ['A', 'B', null]);
      expect([for (final s in allocation.slices) s.permille], [400, 300, 300]);
      expect(allocation.slices.last.isOther, isTrue);
    });

    test('is empty when there is no value', () {
      expect(Allocation.of(positions({'A': 0}), maxNamed: 5).isEmpty, isTrue);
      expect(Allocation.of(const [], maxNamed: 5).isEmpty, isTrue);
    });
  });

  test(
    'slices keep their order while prices tick; sizes follow value',
    () async {
      final h = createHarness();
      final account = h.container.read(accountProvider.notifier);
      // Invested: RELIANCE ₹3,000 > INFY ₹1,500.
      await account.placeMarketOrder(
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 3,
      );
      await account.placeMarketOrder(
        symbol: 'INFY',
        side: OrderSide.buy,
        quantity: 1,
      );

      var notifications = 0;
      final sub = h.container.listen(
        allocationProvider,
        (_, _) => notifications++,
      );
      expect([for (final s in sub.read().slices) s.permille], [667, 333]);

      // A move too small to change any displayed share doesn't notify.
      h.feed.emit({'INFY': 150005});
      expect(notifications, 0);

      // INFY quadruples past RELIANCE in value: shares change, order doesn't.
      h.feed.emit({'INFY': 600000});
      final slices = sub.read().slices;
      expect([for (final s in slices) s.symbol], ['RELIANCE', 'INFY']);
      expect([for (final s in slices) s.permille], [333, 667]);
      h.container.dispose();
    },
  );
}
