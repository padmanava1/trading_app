import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';

/// One slice of the allocation chart; [symbol] is null for "Other".
@immutable
final class AllocationSlice {
  const AllocationSlice({required this.symbol, required this.permille});

  final String? symbol;

  /// Share of current value in tenths of a percent (0–1000).
  final int permille;

  bool get isOther => symbol == null;

  @override
  bool operator ==(Object other) =>
      other is AllocationSlice &&
      other.symbol == symbol &&
      other.permille == permille;

  @override
  int get hashCode => Object.hash(symbol, permille);
}

/// How the portfolio's current value splits across holdings.
///
/// Shares are integer permille rounded with the largest-remainder method, so
/// the slices always add up to exactly 100.0%. Value equality means the
/// chart only rebuilds when a displayed share actually changes, not on every
/// tick.
@immutable
final class Allocation {
  Allocation._(List<AllocationSlice> slices)
    : slices = List.unmodifiable(slices);

  /// Builds slices from [positions] in the given (display) order. The first
  /// [maxNamed] get their own slice; any after that fold into one "Other".
  factory Allocation.of(
    List<({String symbol, Money value})> positions, {
    required int maxNamed,
  }) {
    assert(maxNamed >= 1, 'need at least one named slice');
    final fold = positions.length > maxNamed;
    final shown = fold ? positions.take(maxNamed) : positions;
    final parts = <({String? symbol, int paise})>[
      for (final p in shown) (symbol: p.symbol, paise: p.value.paise),
      if (fold)
        (
          symbol: null,
          paise: Money.sum(positions.skip(maxNamed).map((p) => p.value)).paise,
        ),
    ];

    final total = parts.fold<int>(0, (sum, p) => sum + p.paise);
    if (total <= 0) return Allocation._(const []);

    const whole = 1000;
    final shares = [for (final p in parts) p.paise * whole ~/ total];
    final remainders = [for (final p in parts) p.paise * whole % total];
    var missing = whole - shares.fold<int>(0, (a, b) => a + b);
    final byRemainder = List.generate(parts.length, (i) => i)
      ..sort((a, b) {
        final r = remainders[b].compareTo(remainders[a]);
        return r != 0 ? r : a.compareTo(b);
      });
    for (final i in byRemainder) {
      if (missing == 0) break;
      shares[i]++;
      missing--;
    }

    return Allocation._([
      for (var i = 0; i < parts.length; i++)
        AllocationSlice(symbol: parts[i].symbol, permille: shares[i]),
    ]);
  }

  final List<AllocationSlice> slices;

  bool get isEmpty => slices.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is Allocation && listEquals(other.slices, slices);

  @override
  int get hashCode => Object.hashAll(slices);
}
