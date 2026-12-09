import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../../theme/app_dimens.dart';

/// Paints a price line from evenly spaced samples (in paise), optionally
/// with an area fill, a dashed reference line and a scrub marker.
///
/// [tip], when given, is appended as the newest point. It lets the line's
/// end follow every tick while the sampled history only changes once a
/// second.
///
/// Repaints only when an input actually changes; owners should wrap it in a
/// [RepaintBoundary] so a repaint never spreads to neighbouring widgets.
class PriceLinePainter extends CustomPainter {
  const PriceLinePainter({
    required this.samples,
    required this.color,
    required this.strokeWidth,
    this.tip,
    this.sampleOffset = 0,
    this.reference,
    this.referenceColor,
    this.fill = false,
    this.markerIndex,
    this.markerRingColor,
    this.markerSize = AppSizes.chartMarker,
    this.markerLineColor,
  });

  final Int32List samples;
  final int? tip;

  /// Added to every sample (not [tip] or [reference]), e.g. to draw one
  /// history at another exchange's price level without copying it.
  final int sampleOffset;

  /// Horizontal reference value (e.g. previous close). Drawn only when it
  /// falls inside the data range, so it never squashes the line.
  final int? reference;
  final Color? referenceColor;
  final Color color;
  final double strokeWidth;
  final bool fill;

  /// Point to highlight (index into samples + tip), e.g. while scrubbing.
  final int? markerIndex;
  final Color? markerRingColor;
  final double markerSize;
  final Color? markerLineColor;

  static const double _verticalPaddingFraction = 0.08;
  static const double _dash = 4;
  static const double _dashGap = 4;
  static const double _fillOpacity = 0.18;

  int get pointCount => samples.length + (tip == null ? 0 : 1);

  int _valueAt(int index) =>
      index < samples.length ? samples[index] + sampleOffset : tip!;

  /// X position of point [index] in a chart [width] wide.
  static double xFor(int index, int count, double width) =>
      count <= 1 ? width : index * width / (count - 1);

  /// Nearest point index to horizontal position [dx].
  static int indexAt(double dx, int count, double width) {
    if (count <= 1 || width <= 0) return count - 1;
    return (dx / width * (count - 1)).round().clamp(0, count - 1);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final count = pointCount;
    if (count == 0 || size.isEmpty) return;

    var low = _valueAt(0);
    var high = low;
    for (var i = 1; i < count; i++) {
      final value = _valueAt(i);
      low = math.min(low, value);
      high = math.max(high, value);
    }
    final span = high - low;
    final pad = span == 0 ? 1.0 : span * _verticalPaddingFraction;
    final minY = low - pad;
    final maxY = high + pad;
    double y(num value) =>
        size.height - (value - minY) / (maxY - minY) * size.height;

    final reference = this.reference;
    if (reference != null && reference >= low && reference <= high) {
      _dashedLine(canvas, size.width, y(reference));
    }

    final line = Path()..moveTo(xFor(0, count, size.width), y(_valueAt(0)));
    for (var i = 1; i < count; i++) {
      line.lineTo(xFor(i, count, size.width), y(_valueAt(i)));
    }

    if (fill) {
      final area = Path.from(line)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height), [
            color.withValues(alpha: _fillOpacity),
            color.withValues(alpha: 0),
          ]),
      );
    }

    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );

    final marker = markerIndex;
    if (marker != null && marker >= 0 && marker < count) {
      final point = Offset(
        xFor(marker, count, size.width),
        y(_valueAt(marker)),
      );
      if (markerLineColor != null) {
        canvas.drawLine(
          Offset(point.dx, 0),
          Offset(point.dx, size.height),
          Paint()
            ..color = markerLineColor!
            ..strokeWidth = 1,
        );
      }
      // Surface ring, then the dot, so the marker separates from the line.
      canvas
        ..drawCircle(
          point,
          markerSize / 2 + 2,
          Paint()..color = markerRingColor ?? const Color(0x00000000),
        )
        ..drawCircle(point, markerSize / 2, Paint()..color = color);
    }
  }

  void _dashedLine(Canvas canvas, double width, double dy) {
    final paint = Paint()
      ..color = referenceColor ?? color.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    for (double x = 0; x < width; x += _dash + _dashGap) {
      canvas.drawLine(
        Offset(x, dy),
        Offset(math.min(x + _dash, width), dy),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(PriceLinePainter old) =>
      !_sameValues(old.samples, samples) ||
      old.tip != tip ||
      old.sampleOffset != sampleOffset ||
      old.reference != reference ||
      old.color != color ||
      old.markerIndex != markerIndex ||
      old.referenceColor != referenceColor ||
      old.markerRingColor != markerRingColor ||
      old.markerLineColor != markerLineColor;

  static bool _sameValues(Int32List a, Int32List b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
