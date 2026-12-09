import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import '../../market/domain/exchange.dart';

enum OrderSide {
  buy,
  sell;

  static OrderSide parse(String? value) =>
      values.firstWhere((side) => side.name == value, orElse: () => buy);
}

/// An executed market order (the simulator fills market orders instantly).
@immutable
final class Order {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
    required this.placedAt,
    required this.cashAfter,
    this.exchange = Exchange.nse,
    this.realisedPnl,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    final realised = json['realisedPnl'] as int?;
    return Order(
      id: json['id'] as String,
      symbol: json['symbol'] as String,
      side: OrderSide.parse(json['side'] as String?),
      quantity: json['quantity'] as int,
      price: Money(json['price'] as int),
      placedAt: DateTime.fromMillisecondsSinceEpoch(json['placedAt'] as int),
      cashAfter: Money(json['cashAfter'] as int),
      // Orders saved before exchanges existed were all NSE.
      exchange: Exchange.parse(json['exchange'] as String?),
      realisedPnl: realised == null ? null : Money(realised),
    );
  }

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;

  /// Fill price: the LTP at the moment of submission.
  final Money price;
  final DateTime placedAt;

  /// Wallet balance right after this order settled.
  final Money cashAfter;

  final Exchange exchange;

  /// For sells: proceeds minus the cost basis of the shares sold.
  final Money? realisedPnl;

  Money get value => price * quantity;

  Map<String, dynamic> toJson() => {
    'id': id,
    'symbol': symbol,
    'side': side.name,
    'quantity': quantity,
    'price': price.paise,
    'placedAt': placedAt.millisecondsSinceEpoch,
    'cashAfter': cashAfter.paise,
    'exchange': exchange.name,
    if (realisedPnl != null) 'realisedPnl': realisedPnl!.paise,
  };

  @override
  bool operator ==(Object other) => other is Order && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
