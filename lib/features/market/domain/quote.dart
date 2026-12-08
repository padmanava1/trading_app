import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';

/// A single price update emitted by a market feed.
@immutable
final class PriceTick {
  const PriceTick({
    required this.symbol,
    required this.price,
    required this.timestamp,
  });

  final String symbol;
  final Money price;
  final DateTime timestamp;

  @override
  String toString() => 'PriceTick($symbol, ${price.paise}p)';
}

/// The current market state of one symbol.
///
/// Equality deliberately ignores [updatedAt]: a tick that doesn't move the
/// price produces an equal quote, so nothing downstream rebuilds for it.
@immutable
final class Quote {
  const Quote({
    required this.symbol,
    required this.ltp,
    required this.previousClose,
    required this.previousLtp,
    required this.updatedAt,
  });

  factory Quote.initial({
    required String symbol,
    required Money previousClose,
    required Money ltp,
    required DateTime at,
  }) {
    return Quote(
      symbol: symbol,
      ltp: ltp,
      previousClose: previousClose,
      previousLtp: ltp,
      updatedAt: at,
    );
  }

  final String symbol;

  /// Last traded price.
  final Money ltp;

  /// Reference price that day change is measured from.
  final Money previousClose;

  /// LTP before the latest tick; gives the direction of the last move.
  final Money previousLtp;
  final DateTime updatedAt;

  Money get change => ltp - previousClose;
  double get changePercent => change.percentOf(previousClose);

  /// +1 last tick moved up, -1 down, 0 unchanged.
  int get tickDirection => ltp.compareTo(previousLtp).sign;

  /// Applies a tick, or returns `this` if the price didn't move.
  Quote withTick(PriceTick tick) {
    if (tick.price == ltp) return this;
    return Quote(
      symbol: symbol,
      ltp: tick.price,
      previousClose: previousClose,
      previousLtp: ltp,
      updatedAt: tick.timestamp,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Quote &&
      other.symbol == symbol &&
      other.ltp == ltp &&
      other.previousClose == previousClose &&
      other.previousLtp == previousLtp;

  @override
  int get hashCode => Object.hash(symbol, ltp, previousClose, previousLtp);

  @override
  String toString() => 'Quote($symbol, ltp: ${ltp.paise}p)';
}
