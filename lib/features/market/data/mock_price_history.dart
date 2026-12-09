import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import '../domain/price_band.dart';

/// Daily closing prices of one symbol, oldest first, one per trading day.
@immutable
final class DailyHistory {
  DailyHistory({required this.closes, required List<DateTime> dates})
    : dates = List.unmodifiable(dates),
      assert(closes.length == dates.length, 'one date per close');

  final Int32List closes;
  final List<DateTime> dates;

  int get length => closes.length;
}

/// Deterministic mock of past market data (the "historical" half of the
/// mock market-data service; the live half is `MockMarketFeed`).
///
/// Each symbol gets its own seed (a stable hash of its name), drift and
/// volatility, so its past looks the same on every launch. History is
/// generated *backwards* from the feed's previous close, so the past always
/// joins today's prices exactly.
abstract final class MockPriceHistory {
  static const int _tradingDaysPerYear = 252;

  /// NSE session: 09:15 to 15:30.
  static const Duration _sessionOpen = Duration(hours: 9, minutes: 15);
  static const Duration _sessionLength = Duration(minutes: 375);

  /// [days] + 1 closes ending at [lastClose] on [lastDate] (the extra one
  /// is the close before the first day, where a chart starts).
  static DailyHistory daily({
    required String symbol,
    required Money lastClose,
    required DateTime lastDate,
    required int days,
  }) {
    final random = math.Random(stableHash(symbol));
    final annualDrift = 0.06 + random.nextDouble() * 0.12; // 6–18 %
    final annualVol = 0.18 + random.nextDouble() * 0.12; // 18–30 %
    final drift = annualDrift / _tradingDaysPerYear;
    final vol = annualVol / math.sqrt(_tradingDaysPerYear);

    final count = days + 1;
    final closes = Int32List(count);
    final dates = List<DateTime>.filled(count, lastDate);
    var logPrice = math.log(lastClose.paise);
    var date = _dateOnly(lastDate);
    for (var i = count - 1; i >= 0; i--) {
      closes[i] = i == count - 1
          ? lastClose.paise
          : PriceBand.roundToTick(math.exp(logPrice));
      dates[i] = date;
      // Step back one day: undo that day's log return.
      logPrice -= drift - vol * vol / 2 + vol * _gaussian(random);
      date = previousTradingDay(date);
    }
    return DailyHistory(closes: closes, dates: dates);
  }

  /// Intraday path through the last [days] closes of [history]:
  /// [pointsPerDay] points per day on a Brownian bridge between consecutive
  /// closes, so every day still ends exactly at its real close. Starts with
  /// the close before the window.
  static ({Int32List prices, List<DateTime> times}) intraday({
    required String symbol,
    required DailyHistory history,
    required int days,
    required int pointsPerDay,
  }) {
    final random = math.Random(stableHash('$symbol/$days/$pointsPerDay'));
    final first = history.length - days - 1;
    final prices = <int>[history.closes[first]];
    final times = <DateTime>[_sessionClose(history.dates[first])];
    final stepLength = _sessionLength ~/ pointsPerDay;
    // Spread a typical day's move over the day's points.
    final stepVol = 0.012 / math.sqrt(pointsPerDay);

    for (var d = first + 1; d < history.length; d++) {
      final from = math.log(history.closes[d - 1]);
      final to = math.log(history.closes[d]);
      final walk = List<double>.filled(pointsPerDay + 1, 0);
      for (var j = 1; j <= pointsPerDay; j++) {
        walk[j] = walk[j - 1] + stepVol * _gaussian(random);
      }
      final open = history.dates[d].add(_sessionOpen);
      for (var j = 1; j <= pointsPerDay; j++) {
        final t = j / pointsPerDay;
        final bridge = walk[j] - t * walk[pointsPerDay];
        prices.add(
          j == pointsPerDay
              ? history.closes[d]
              : PriceBand.roundToTick(
                  math.exp(from + (to - from) * t + bridge),
                ),
        );
        times.add(open.add(stepLength * j));
      }
    }
    return (prices: Int32List.fromList(prices), times: times);
  }

  /// The weekday before [date] (exchange holidays are not modelled).
  static DateTime previousTradingDay(DateTime date) {
    var day = _dateOnly(date).subtract(const Duration(days: 1));
    while (day.weekday == DateTime.saturday || day.weekday == DateTime.sunday) {
      day = day.subtract(const Duration(days: 1));
    }
    return day;
  }

  /// 32-bit FNV-1a: unlike `String.hashCode`, identical on every run.
  ///
  /// The multiply by the FNV prime (2²⁴ + 0x193) is split so intermediate
  /// values stay below 2⁵³, keeping it exact when compiled to JavaScript.
  static int stableHash(String text) {
    var hash = 0x811c9dc5;
    for (final unit in text.codeUnits) {
      final x = hash ^ unit;
      hash = (x * 0x193 + (x & 0xFF) * 0x1000000) & 0xFFFFFFFF;
    }
    return hash;
  }

  static DateTime _dateOnly(DateTime t) => DateTime(t.year, t.month, t.day);

  static DateTime _sessionClose(DateTime date) =>
      date.add(_sessionOpen + _sessionLength);

  static double _gaussian(math.Random random) {
    final u1 = 1.0 - random.nextDouble();
    final u2 = random.nextDouble();
    return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
  }
}
