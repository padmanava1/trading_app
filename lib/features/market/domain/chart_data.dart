import 'package:flutter/foundation.dart';

import 'chart_range.dart';

/// Points of one chart (paise, oldest first) with their timestamps.
///
/// Excludes the live price: the chart appends that itself, so the line's
/// tip follows every tick without this object being rebuilt.
@immutable
final class ChartData {
  const ChartData({
    required this.range,
    required this.samples,
    required this.times,
    this.reference,
  });

  final ChartRange range;
  final Int32List samples;
  final TimeAxis times;

  /// Dashed reference level (the previous close on the 1D chart).
  final int? reference;

  int get length => samples.length;
}
