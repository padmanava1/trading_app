import 'package:intl/intl.dart';

import '../money/money.dart';

/// Display formatting for money, quantities, percentages and timestamps.
///
/// Money is formatted straight from integer paise (never via `double`) using
/// Indian digit grouping: 12,34,567.80.
abstract final class Formatters {
  static const String _rupee = '₹';
  static const String _minus = '-';
  static const String _plus = '+';

  static final DateFormat _dateTime = DateFormat('d MMM yyyy, hh:mm:ss a');
  static final DateFormat _compact = DateFormat('d MMM, hh:mm a');
  static final DateFormat _time = DateFormat('h:mm a');
  static final DateFormat _dayTime = DateFormat('EEE d MMM, h:mm a');
  static final DateFormat _date = DateFormat('d MMM yyyy');

  /// `10:42 AM`.
  static String time(DateTime value) => _time.format(value);

  /// `Tue 3 Dec, 11:30 AM`.
  static String dayTime(DateTime value) => _dayTime.format(value);

  /// `3 Dec 2025`.
  static String date(DateTime value) => _date.format(value);

  /// `2,450.35` (no symbol). Used for prices in dense rows.
  static String price(Money value) => _format(value, symbol: false);

  /// `₹2,450.35`.
  static String money(Money value) => _format(value, symbol: true);

  /// `+₹1,234.50` / `-₹1,234.50` / `₹0.00`.
  static String signedMoney(Money value, {bool symbol = true}) {
    final body = _format(value.abs(), symbol: symbol);
    if (value.isPositive) return '$_plus$body';
    if (value.isNegative) return '$_minus$body';
    return body;
  }

  /// `+1.23%` / `-0.45%` / `0.00%`.
  static String signedPercent(double percent) {
    final fixed = percent.abs().toStringAsFixed(2);
    // A tiny negative like -0.001 rounds to "0.00" and should not read "-0.00%".
    if (fixed == '0.00') return '0.00%';
    return '${percent > 0 ? _plus : _minus}$fixed%';
  }

  /// `1,250` with Indian grouping.
  static String quantity(int value) =>
      '${value < 0 ? _minus : ''}${_groupIndian(value.abs().toString())}';

  static String dateTime(DateTime value) => _dateTime.format(value);

  /// `8 Dec, 04:40 PM` for dense lists.
  static String compactDateTime(DateTime value) => _compact.format(value);

  /// `₹20,03,456 Cr` (display-only figures such as market cap).
  static String crore(double value) =>
      '$_rupee${_groupIndian(value.round().abs().toString())} Cr';

  /// `28.74` (ratios such as P/E).
  static String ratio(double value) => value.toStringAsFixed(2);

  /// `1.23%` (unsigned).
  static String percent(double value) => '${value.toStringAsFixed(2)}%';

  static String _format(Money value, {required bool symbol}) {
    final paise = value.paise.abs();
    final rupees = paise ~/ Money.paisePerRupee;
    final fraction = (paise % Money.paisePerRupee).toString().padLeft(2, '0');
    final sign = value.isNegative ? _minus : '';
    final prefix = symbol ? _rupee : '';
    return '$sign$prefix${_groupIndian(rupees.toString())}.$fraction';
  }

  /// Groups an unsigned digit string as 12,34,56,789 (last 3, then pairs).
  static String _groupIndian(String digits) {
    if (digits.length <= 3) return digits;
    final head = digits.substring(0, digits.length - 3);
    final tail = digits.substring(digits.length - 3);
    final buffer = StringBuffer();
    final offset = head.length % 2;
    for (var i = 0; i < head.length; i++) {
      if (i != 0 && (i - offset) % 2 == 0) buffer.write(',');
      buffer.write(head[i]);
    }
    return '$buffer,$tail';
  }
}
