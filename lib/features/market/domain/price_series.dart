import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';

/// Fixed-capacity, immutable window of evenly spaced price samples (oldest
/// first), used to draw charts.
///
/// Prices are stored as paise in an [Int32List] (4 bytes per sample), so the
/// whole app's history (10 symbols × 300 samples) is ~12 KB. Appending
/// returns a new series; once full, the oldest sample is dropped.
@immutable
final class PriceSeries {
  PriceSeries._(this._paise, this.capacity);

  factory PriceSeries.of(Iterable<Money> prices, {required int capacity}) {
    assert(capacity > 0, 'capacity must be positive');
    final all = [for (final price in prices) price.paise];
    final kept = all.length > capacity
        ? all.sublist(all.length - capacity)
        : all;
    return PriceSeries._(Int32List.fromList(kept), capacity);
  }

  final Int32List _paise;
  final int capacity;

  int get length => _paise.length;
  bool get isEmpty => _paise.isEmpty;

  /// Sample at [index] (0 = oldest).
  Money operator [](int index) => Money(_paise[index]);

  Money get first => Money(_paise.first);
  Money get last => Money(_paise.last);

  late final Money min = Money(_paise.reduce(math.min));
  late final Money max = Money(_paise.reduce(math.max));

  /// Raw paise values for painters (read-only view, no copy).
  Int32List get paise => _paise.asUnmodifiableView();

  PriceSeries append(Money price) {
    // Keep the newest `capacity - 1` samples, then add the new one.
    final keep = math.min(_paise.length, capacity - 1);
    final next = Int32List(keep + 1)
      ..setRange(0, keep, _paise, _paise.length - keep)
      ..[keep] = price.paise;
    return PriceSeries._(next, capacity);
  }
}
