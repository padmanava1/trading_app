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
    required this.open,
    required this.high,
    required this.low,
    required this.updatedAt,
  });

  /// Quote at subscription time. [session] is today's trading so far
  /// (oldest first); it sets the open and the day's range.
  factory Quote.initial({
    required String symbol,
    required Money previousClose,
    required Money ltp,
    required DateTime at,
    List<Money> session = const [],
  }) {
    var high = ltp;
    var low = ltp;
    for (final price in session) {
      if (price > high) high = price;
      if (price < low) low = price;
    }
    return Quote(
      symbol: symbol,
      ltp: ltp,
      previousClose: previousClose,
      previousLtp: ltp,
      open: session.isEmpty ? ltp : session.first,
      high: high,
      low: low,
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

  /// Today's first traded price and range so far.
  final Money open;
  final Money high;
  final Money low;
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
      open: open,
      high: tick.price > high ? tick.price : high,
      low: tick.price < low ? tick.price : low,
      updatedAt: tick.timestamp,
    );
  }

  /// The same quote with every price moved by [basis] (e.g. another
  /// exchange's quote derived from this one). Returns `this` for zero.
  Quote shiftedBy(Money basis) {
    if (basis.isZero) return this;
    return Quote(
      symbol: symbol,
      ltp: ltp + basis,
      previousClose: previousClose + basis,
      previousLtp: previousLtp + basis,
      open: open + basis,
      high: high + basis,
      low: low + basis,
      updatedAt: updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Quote &&
      other.symbol == symbol &&
      other.ltp == ltp &&
      other.previousClose == previousClose &&
      other.previousLtp == previousLtp &&
      other.open == open &&
      other.high == high &&
      other.low == low;

  @override
  int get hashCode =>
      Object.hash(symbol, ltp, previousClose, previousLtp, open, high, low);

  @override
  String toString() => 'Quote($symbol, ltp: ${ltp.paise}p)';
}
