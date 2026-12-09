import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import '../../market/domain/exchange.dart';
import 'holding.dart';
import 'order.dart';
import 'order_rules.dart';

/// Result of a successfully executed order.
typedef TradeResult = ({TradingAccount account, Order order});

/// Aggregate of everything an order touches: cash, holdings and the order
/// log. Execution is a pure function from one immutable account to the next,
/// so the state is always consistent and trivially testable.
@immutable
final class TradingAccount {
  TradingAccount({
    required this.cash,
    required Map<String, Holding> holdings,
    required List<Order> orders,
  }) : holdings = Map.unmodifiable(holdings),
       orders = List.unmodifiable(orders);

  final Money cash;
  final Map<String, Holding> holdings;

  /// Newest first.
  final List<Order> orders;

  int heldQuantity(String symbol) => holdings[symbol]?.quantity ?? 0;

  Order? orderById(String id) {
    for (final order in orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  /// Why an order of [quantity] at [price] would be rejected, or `null` if it
  /// can be executed. Shared by the live ticket preview and [execute].
  OrderRejection? check({
    required String symbol,
    required OrderSide side,
    required int quantity,
    required Money price,
  }) {
    if (quantity <= 0) return InvalidOrderQuantity(quantity);
    switch (side) {
      case OrderSide.buy:
        final cost = price * quantity;
        if (cost > cash) {
          return InsufficientFunds(required: cost, available: cash);
        }
      case OrderSide.sell:
        final held = heldQuantity(symbol);
        if (quantity > held) {
          return InsufficientHoldings(held: held, requested: quantity);
        }
    }
    return null;
  }

  /// Fills a market order at [price]. Throws [OrderRejection] if invalid.
  ///
  /// Buy: cash decreases by `qty × price`; the holding is created or its
  /// quantity and cost basis grow (average cost updates implicitly).
  /// Sell: cash increases by `qty × price`; cost basis shrinks
  /// proportionally; the holding is removed when quantity reaches zero.
  TradeResult execute({
    required String orderId,
    required String symbol,
    required OrderSide side,
    required int quantity,
    required Money price,
    required DateTime at,
    required int maxOrders,
    Exchange exchange = Exchange.nse,
  }) {
    final rejection = check(
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: price,
    );
    if (rejection != null) throw rejection;

    final value = price * quantity;
    final current = holdings[symbol];
    final nextHoldings = Map.of(holdings);
    final Money nextCash;
    Money? realised;

    switch (side) {
      case OrderSide.buy:
        nextCash = cash - value;
        nextHoldings[symbol] = Holding(
          symbol: symbol,
          quantity: (current?.quantity ?? 0) + quantity,
          invested: (current?.invested ?? Money.zero) + value,
        );
      case OrderSide.sell:
        final held = current!; // guaranteed by check()
        nextCash = cash + value;
        final remaining = held.quantity - quantity;
        final remainingCost = held.invested.scaled(remaining, held.quantity);
        realised = value - (held.invested - remainingCost);
        if (remaining == 0) {
          nextHoldings.remove(symbol);
        } else {
          nextHoldings[symbol] = Holding(
            symbol: symbol,
            quantity: remaining,
            invested: remainingCost,
          );
        }
    }

    final order = Order(
      id: orderId,
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: price,
      placedAt: at,
      cashAfter: nextCash,
      exchange: exchange,
      realisedPnl: realised,
    );
    final nextOrders = [order, ...orders.take(maxOrders - 1)];

    return (
      account: TradingAccount(
        cash: nextCash,
        holdings: nextHoldings,
        orders: nextOrders,
      ),
      order: order,
    );
  }
}
