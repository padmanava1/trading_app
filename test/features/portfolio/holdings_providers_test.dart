import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/portfolio/application/holdings_providers.dart';
import 'package:trading_app/features/portfolio/domain/holding_valuation.dart';
import 'package:trading_app/features/trading/application/account_notifier.dart';
import 'package:trading_app/features/trading/domain/order.dart';

import '../../helpers/test_harness.dart';

void main() {
  test('P&L sort reorders when a row crosses from loss to gain', () async {
    final h = createHarness();
    final account = h.container.read(accountProvider.notifier);
    // Buy RELIANCE and INFY at their reference prices.
    await account.placeMarketOrder(
      symbol: 'RELIANCE',
      side: OrderSide.buy,
      quantity: 10,
    );
    await account.placeMarketOrder(
      symbol: 'INFY',
      side: OrderSide.buy,
      quantity: 10,
    );

    final order = h.container.listen(sortedHoldingsProvider, (_, _) {});
    final summary = h.container.listen(portfolioSummaryProvider, (_, _) {});

    // RELIANCE +₹100, INFY -₹50 → RELIANCE first (P&L desc is default).
    h.feed.emit({'RELIANCE': 101000, 'INFY': 149500});
    expect(order.read().symbols, ['RELIANCE', 'INFY']);

    // INFY rallies into profit above RELIANCE → order flips.
    h.feed.emit({'INFY': 152000});
    expect(order.read().symbols, ['INFY', 'RELIANCE']);

    // Summary equals the sum of the individual rows at this moment.
    final rows = order.read().symbols.map(
      (s) => h.container.read(holdingValuationProvider(s))!,
    );
    expect(summary.read().pnl, Money.sum(rows.map((r) => r.pnl)));
    expect(
      summary.read().currentValue,
      Money.sum(rows.map((r) => r.currentValue)),
    );
    expect(summary.read().invested, const Money(1000000 + 1500000));

    h.container
        .read(holdingsSortProvider.notifier)
        .select(HoldingsSortField.symbol);
    expect(order.read().symbols, ['INFY', 'RELIANCE']);
    h.container
        .read(holdingsSortProvider.notifier)
        .select(HoldingsSortField.symbol); // toggles to Z→A
    expect(order.read().symbols, ['RELIANCE', 'INFY']);
    h.container.dispose();
  });

  test('sorted order does not notify when ticks keep the same order', () async {
    final h = createHarness();
    await h.container
        .read(accountProvider.notifier)
        .placeMarketOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 1);
    var notifications = 0;
    h.container.listen(sortedHoldingsProvider, (_, _) => notifications++);
    for (var p = 300005; p < 300100; p += 5) {
      h.feed.emit({'TCS': p});
    }
    expect(notifications, 0);
    h.container.dispose();
  });
}
