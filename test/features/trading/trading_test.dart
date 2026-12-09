import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/features/market/domain/exchange.dart';
import 'package:trading_app/features/trading/application/account_notifier.dart';
import 'package:trading_app/features/trading/application/order_ticket_providers.dart';
import 'package:trading_app/features/trading/domain/order.dart';
import 'package:trading_app/features/trading/domain/order_rules.dart';
import 'package:trading_app/features/trading/domain/trading_account.dart';

import '../../helpers/test_harness.dart';

void main() {
  group('QuantityInput', () {
    QuantityError? errorOf(String text) => switch (QuantityInput.parse(text)) {
      InvalidQuantity(:final error) => error,
      ValidQuantity() => null,
    };

    test('accepts positive whole numbers', () {
      expect((QuantityInput.parse(' 25 ') as ValidQuantity).value, 25);
      expect((QuantityInput.parse('007') as ValidQuantity).value, 7);
    });

    test('rejects empty, fractional, negative, zero and too large', () {
      expect(errorOf(''), QuantityError.empty);
      expect(errorOf('1.5'), QuantityError.notWholeNumber);
      expect(errorOf('abc'), QuantityError.notWholeNumber);
      expect(errorOf('-3'), QuantityError.notPositive);
      expect(errorOf('-1.5'), QuantityError.notPositive);
      expect(errorOf('0'), QuantityError.notPositive);
      expect(errorOf('000'), QuantityError.notPositive);
      expect(
        errorOf('${AppConstants.maxOrderQuantity + 1}'),
        QuantityError.tooLarge,
      );
      expect(errorOf('99999999999999999999'), QuantityError.tooLarge);
    });
  });

  group('TradingAccount.execute', () {
    final empty = TradingAccount(
      cash: const Money.rupees(10000),
      holdings: const {},
      orders: const [],
    );

    TradeResult run(
      TradingAccount account,
      OrderSide side,
      int qty,
      int pricePaise,
    ) => account.execute(
      orderId: 'id-$side-$qty-$pricePaise',
      symbol: 'TCS',
      side: side,
      quantity: qty,
      price: Money(pricePaise),
      at: DateTime(2026),
      maxOrders: 3,
    );

    test('buy debits cash and creates a holding', () {
      final r = run(empty, OrderSide.buy, 3, 100010); // 3 × ₹1,000.10
      expect(r.account.cash, const Money(1000000 - 300030));
      expect(r.account.holdings['TCS']!.quantity, 3);
      expect(r.account.holdings['TCS']!.invested, const Money(300030));
      expect(r.order.value, const Money(300030));
      expect(r.order.cashAfter, r.account.cash);
    });

    test('second buy updates quantity and average cost', () {
      final first = run(empty, OrderSide.buy, 1, 100000).account;
      final second = run(first, OrderSide.buy, 2, 100015).account;
      final holding = second.holdings['TCS']!;
      expect(holding.quantity, 3);
      expect(holding.invested, const Money(300030));
      expect(holding.averageCost, const Money(100010));
    });

    test('partial sell reduces basis proportionally and books P&L', () {
      final bought = run(empty, OrderSide.buy, 3, 100000).account;
      final r = run(bought, OrderSide.sell, 1, 110000);
      expect(r.account.holdings['TCS']!.quantity, 2);
      expect(r.account.holdings['TCS']!.invested, const Money(200000));
      expect(r.order.realisedPnl, const Money(10000));
      expect(r.account.cash, bought.cash + const Money(110000));
    });

    test('selling the full quantity removes the holding', () {
      final bought = run(empty, OrderSide.buy, 2, 100000).account;
      final r = run(bought, OrderSide.sell, 2, 90000);
      expect(r.account.holdings.containsKey('TCS'), isFalse);
      expect(r.order.realisedPnl, const Money(-20000));
    });

    test('blocks buys over the balance', () {
      expect(
        () => run(empty, OrderSide.buy, 11, 100000),
        throwsA(
          isA<InsufficientFunds>().having(
            (e) => e.shortfall,
            'shortfall',
            const Money.rupees(1000),
          ),
        ),
      );
    });

    test('blocks overselling and selling unheld stock', () {
      expect(
        () => run(empty, OrderSide.sell, 1, 100000),
        throwsA(isA<InsufficientHoldings>()),
      );
      final bought = run(empty, OrderSide.buy, 2, 100000).account;
      expect(
        () => run(bought, OrderSide.sell, 3, 100000),
        throwsA(isA<InsufficientHoldings>()),
      );
    });

    test('caps order history, newest first', () {
      var account = empty;
      for (var i = 1; i <= 5; i++) {
        account = run(account, OrderSide.buy, 1, 1000 + i).account;
      }
      expect(account.orders.length, 3);
      expect(account.orders.first.price, const Money(1005));
    });
  });

  group('AccountNotifier', () {
    test('fills at the LTP at submit time and survives restart', () async {
      final h = createHarness();
      h.feed.emit({'RELIANCE': 101005});
      final order = await h.container
          .read(accountProvider.notifier)
          .placeMarketOrder(
            symbol: 'RELIANCE',
            side: OrderSide.buy,
            quantity: 10,
          );
      expect(order.price, const Money(101005));
      expect(
        h.container.read(accountProvider).cash,
        AppConstants.initialWalletBalance - const Money(1010050),
      );
      h.container.dispose();

      // "Restart": a new container over the same storage.
      final restarted = createHarness(store: h.store);
      final account = restarted.container.read(accountProvider);
      expect(account.holdings['RELIANCE']!.quantity, 10);
      expect(account.orders.single.id, order.id);
      expect(
        account.cash,
        AppConstants.initialWalletBalance - const Money(1010050),
      );
      restarted.container.dispose();
    });
  });

  group('OrderPreview', () {
    test('order value and funds check follow live ticks', () {
      final h = createHarness();
      const args = (
        symbol: 'TCS',
        initialSide: OrderSide.buy,
        initialExchange: Exchange.nse,
      );
      final sub = h.container.listen(orderPreviewProvider(args), (_, _) {});
      // ₹10,00,000 balance; 300 × ₹3,000 = ₹9,00,000 fits.
      h.container
          .read(orderDraftProvider(args).notifier)
          .setQuantityText('300');
      expect(sub.read().orderValue, const Money.rupees(900000));
      expect(sub.read().canSubmit, isTrue);

      // Price jumps to ₹3,500 → ₹10,50,000 no longer fits.
      h.feed.emit({'TCS': 350000});
      expect(sub.read().orderValue, const Money.rupees(1050000));
      expect(sub.read().rejection, isA<InsufficientFunds>());
      expect(sub.read().canSubmit, isFalse);

      h.container
          .read(orderDraftProvider(args).notifier)
          .setQuantityText('1.5');
      expect(sub.read().quantityError, QuantityError.notWholeNumber);
      expect(sub.read().canSubmit, isFalse);
      h.container.dispose();
    });
  });

  group('Exchange', () {
    test('BSE is a small fixed spread from the feed price, never zero', () {
      for (final symbol in testPrices.keys) {
        final basis = Exchange.bse.basisFor(symbol);
        expect(basis.isZero, isFalse);
        expect(basis.abs() <= const Money(10), isTrue); // ≤ 2 ticks
        expect(Exchange.nse.basisFor(symbol), Money.zero);
      }
    });

    test('a BSE order fills at the BSE price and survives restart', () async {
      final h = createHarness();
      final order = await h.container
          .read(accountProvider.notifier)
          .placeMarketOrder(
            symbol: 'TCS',
            side: OrderSide.buy,
            quantity: 2,
            exchange: Exchange.bse,
          );
      final bsePrice = testPrices['TCS']! + Exchange.bse.basisFor('TCS');
      expect(order.price, bsePrice);
      expect(order.exchange, Exchange.bse);
      expect(
        h.container.read(accountProvider).cash,
        AppConstants.initialWalletBalance - bsePrice * 2,
      );
      h.container.dispose();

      final restarted = createHarness(store: h.store);
      final saved = restarted.container.read(accountProvider).orders.single;
      expect(saved.exchange, Exchange.bse);
      restarted.container.dispose();
    });

    test('orders saved before exchanges existed load as NSE', () {
      final legacy = Order.fromJson({
        'id': 'X-01',
        'symbol': 'TCS',
        'side': 'buy',
        'quantity': 1,
        'price': 300000,
        'placedAt': 0,
        'cashAfter': 0,
      });
      expect(legacy.exchange, Exchange.nse);
    });
  });
}
