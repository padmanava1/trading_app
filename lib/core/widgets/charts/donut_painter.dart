import 'dart:math' as math;

import 'package:flutter/rendering.dart';

/// One donut segment: its share of the whole (0–1) and colour.
typedef DonutSegment = ({double fraction, Color color});

/// Ring chart drawn clockwise from 12 o'clock, with a small surface gap
/// between neighbouring segments so adjacent colours never touch.
class DonutPainter extends CustomPainter {
  const DonutPainter({
    required this.segments,
    required this.thickness,
    this.gap = 2,
  });

  final List<DonutSegment> segments;
  final double thickness;

  /// Gap between segments, in logical pixels along the ring.
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = (math.min(size.width, size.height) - thickness) / 2;
    if (radius <= 0) return;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: radius,
    );
    final visible = segments.where((s) => s.fraction > 0).toList();
    final gapAngle = visible.length > 1 ? gap / radius : 0.0;

    var start = -math.pi / 2;
    for (final segment in visible) {
      final sweep = segment.fraction * 2 * math.pi;
      final drawn = sweep - gapAngle;
      if (drawn > 0) {
        canvas.drawArc(
          rect,
          start + gapAngle / 2,
          drawn,
          false,
          Paint()
            ..color = segment.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = thickness,
        );
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(DonutPainter old) =>
      old.thickness != thickness ||
      old.gap != gap ||
      old.segments.length != segments.length ||
      !_sameSegments(old.segments, segments);

  static bool _sameSegments(List<DonutSegment> a, List<DonutSegment> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
