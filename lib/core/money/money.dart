import 'package:flutter/foundation.dart';

/// An exact amount of Indian Rupees, stored as an integer number of paise.
///
/// All monetary math in the app goes through this type so that values never
/// pass through binary floating point (`0.1 + 0.2 != 0.3`). Dart `int` is
/// 64-bit on native platforms, which comfortably covers any realistic amount.
@immutable
final class Money implements Comparable<Money> {
  const Money(this.paise);

  /// Whole rupees, e.g. `Money.rupees(2450)` == ₹2,450.00.
  const Money.rupees(int rupees) : paise = rupees * paisePerRupee;

  static const int paisePerRupee = 100;
  static const Money zero = Money(0);

  final int paise;

  bool get isZero => paise == 0;
  bool get isNegative => paise < 0;
  bool get isPositive => paise > 0;

  Money operator +(Money other) => Money(paise + other.paise);
  Money operator -(Money other) => Money(paise - other.paise);
  Money operator -() => Money(-paise);

  /// Price × quantity. Quantities are whole shares, so this stays exact.
  Money operator *(int quantity) => Money(paise * quantity);

  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  Money abs() => isNegative ? -this : this;

  /// Divides into [divisor] parts, rounding half away from zero to the
  /// nearest paisa. Used for derived per-share values such as average cost.
  Money dividedBy(int divisor) {
    assert(divisor != 0, 'Cannot divide money by zero');
    return Money(_roundedDiv(paise, divisor));
  }

  /// `this × numerator ÷ denominator` with a single rounding step, so
  /// proportional splits (e.g. reducing cost basis on a partial sell) don't
  /// accumulate per-share rounding error.
  Money scaled(int numerator, int denominator) {
    assert(denominator != 0, 'Cannot scale money by zero denominator');
    return Money(_roundedDiv(paise * numerator, denominator));
  }

  /// This amount as a percentage of [base], for display only. Returns 0 when
  /// [base] is zero so callers never render `NaN` or `Infinity`.
  double percentOf(Money base) => base.isZero ? 0 : paise * 100 / base.paise;

  static int _roundedDiv(int dividend, int divisor) {
    final negative = (dividend < 0) != (divisor < 0);
    final a = dividend.abs();
    final b = divisor.abs();
    final q = (a + b ~/ 2) ~/ b;
    return negative ? -q : q;
  }

  static Money sum(Iterable<Money> values) =>
      values.fold(zero, (total, value) => total + value);

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) => other is Money && other.paise == paise;

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => 'Money($paise paise)';
}
