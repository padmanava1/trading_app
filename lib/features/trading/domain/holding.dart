import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';

/// A position in one stock.
///
/// The cost basis is stored as the exact total [invested] amount rather than
/// an average price, so repeated buys never accumulate rounding error. The
/// average cost is derived (and rounded) only for display.
@immutable
final class Holding {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.invested,
  }) : assert(quantity > 0, 'A holding must have a positive quantity');

  factory Holding.fromJson(Map<String, dynamic> json) => Holding(
    symbol: json['symbol'] as String,
    quantity: json['quantity'] as int,
    invested: Money(json['invested'] as int),
  );

  final String symbol;
  final int quantity;
  final Money invested;

  Money get averageCost => invested.dividedBy(quantity);

  Map<String, dynamic> toJson() => {
    'symbol': symbol,
    'quantity': quantity,
    'invested': invested.paise,
  };

  @override
  bool operator ==(Object other) =>
      other is Holding &&
      other.symbol == symbol &&
      other.quantity == quantity &&
      other.invested == invested;

  @override
  int get hashCode => Object.hash(symbol, quantity, invested);
}
