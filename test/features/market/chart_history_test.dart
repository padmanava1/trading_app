import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/utils/stable_hash.dart';
import 'package:trading_app/features/market/application/chart_providers.dart';
import 'package:trading_app/features/market/data/mock_price_history.dart';
import 'package:trading_app/features/market/domain/chart_range.dart';

import '../../helpers/test_harness.dart';

void main() {
  final friday = DateTime(2026, 12, 4);

  DailyHistory history({String symbol = 'TCS', int days = 30}) =>
      MockPriceHistory.daily(
        symbol: symbol,
        lastClose: const Money(300000),
        lastDate: friday,
        days: days,
      );

  test('stable hash matches the FNV-1a reference values', () {
    expect(stableHash(''), 0x811c9dc5);
    expect(stableHash('a'), 0xe40c292c);
    expect(stableHash('foobar'), 0xbf9cf968);
  });

  test('daily history is deterministic and ends at the previous close', () {
    final a = history();
    final b = history();
    expect(a.closes, b.closes);
    expect(a.length, 31);
    expect(a.closes.last, 300000);
    expect(a.dates.last, friday);
    expect(history(symbol: 'INFY').closes, isNot(a.closes));
    for (var i = 0; i < a.length; i++) {
      expect(a.closes[i] % FeedConstants.tickSizePaise, 0);
      expect(a.dates[i].weekday, lessThanOrEqualTo(DateTime.friday));
      if (i > 0) expect(a.dates[i].isAfter(a.dates[i - 1]), isTrue);
    }
  });

  test('previous trading day skips weekends', () {
    final monday = DateTime(2026, 12, 7, 10, 30);
    expect(MockPriceHistory.previousTradingDay(monday), friday);
    expect(
      MockPriceHistory.previousTradingDay(DateTime(2026, 12, 9)),
      DateTime(2026, 12, 8),
    );
  });

  test('intraday bridge passes through every daily close', () {
    final daily = history();
    final path = MockPriceHistory.intraday(
      symbol: 'TCS',
      history: daily,
      days: 5,
      pointsPerDay: 25,
    );
    expect(path.prices.length, 1 + 5 * 25);
    for (var d = 0; d <= 5; d++) {
      expect(path.prices[d * 25], daily.closes[daily.length - 6 + d]);
    }
    for (var i = 1; i < path.times.length; i++) {
      expect(path.times[i].isAfter(path.times[i - 1]), isTrue);
    }
  });

  test('chart data covers each range and joins the previous close', () {
    final h = createHarness();
    for (final range in ChartRange.values.where((r) => !r.isIntraday)) {
      final data = h.container.read(chartDataProvider(('TCS', range)));
      final expected = range.isBridged
          ? 1 + range.tradingDays * range.pointsPerDay
          : range.tradingDays ~/ range.stride + 1;
      expect(data.length, expected, reason: range.label);
      expect(data.samples.last, testPrices['TCS']!.paise, reason: range.label);
    }
    final day = h.container.read(chartDataProvider(('TCS', ChartRange.day)));
    expect(day.reference, testPrices['TCS']!.paise);

    final year = h.container.read(yearRangeProvider('TCS'));
    expect(year.low <= testPrices['TCS']!, isTrue);
    expect(year.high >= testPrices['TCS']!, isTrue);
    h.container.dispose();
  });
}
