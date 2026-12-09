import 'package:flutter/foundation.dart';

/// Time window of a price chart.
///
/// [tradingDays] and [pointsPerDay] say how much daily history a range
/// covers and how finely it is drawn; [stride] thins long ranges (e.g. one
/// point per week for 5Y). [day] is today's live session instead.
enum ChartRange {
  day(label: '1D', tradingDays: 0, pointsPerDay: 0),
  week(label: '1W', tradingDays: 5, pointsPerDay: 25), // 15-min points
  month(label: '1M', tradingDays: 21, pointsPerDay: 6), // ~hourly points
  year(label: '1Y', tradingDays: 260, pointsPerDay: 1), // daily closes
  fiveYears(label: '5Y', tradingDays: 1300, pointsPerDay: 1, stride: 5);

  const ChartRange({
    required this.label,
    required this.tradingDays,
    required this.pointsPerDay,
    this.stride = 1,
  });

  final String label;
  final int tradingDays;
  final int pointsPerDay;
  final int stride;

  bool get isIntraday => this == day;

  /// Ranges drawn between daily closes with intraday points.
  bool get isBridged => pointsPerDay > 1;

  /// Trading days of daily history needed to draw every range.
  static final int maxTradingDays = values
      .map((range) => range.tradingDays)
      .reduce((a, b) => a > b ? a : b);
}

/// Timestamps for a chart's points.
@immutable
sealed class TimeAxis {
  const TimeAxis();

  DateTime at(int index);
}

/// Evenly spaced points ending at [last] (index [length] − 1).
final class EvenTimeAxis extends TimeAxis {
  const EvenTimeAxis({
    required this.last,
    required this.step,
    required this.length,
  });

  final DateTime last;
  final Duration step;
  final int length;

  @override
  DateTime at(int index) => last.subtract(step * (length - 1 - index));
}

/// Explicit timestamps (trading days skip weekends, so they aren't even).
final class ListTimeAxis extends TimeAxis {
  ListTimeAxis(List<DateTime> times) : _times = List.unmodifiable(times);

  final List<DateTime> _times;

  @override
  DateTime at(int index) => _times[index];
}
