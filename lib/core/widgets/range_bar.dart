import 'package:flutter/material.dart';

import '../money/money.dart';
import '../theme/app_dimens.dart';
import '../theme/app_palette.dart';
import '../theme/app_typography.dart';
import '../utils/formatters.dart';

/// `Low ──────●──── High` bar locating [value] within a range, with the
/// low and high printed underneath (e.g. today's or the 52-week range).
class RangeBar extends StatelessWidget {
  const RangeBar({
    super.key,
    required this.lowLabel,
    required this.highLabel,
    required this.low,
    required this.high,
    required this.value,
  });

  final String lowLabel;
  final String highLabel;
  final Money low;
  final Money high;
  final Money value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final span = high.paise - low.paise;
    final position = span <= 0
        ? 0.5
        : ((value.paise - low.paise) / span).clamp(0.0, 1.0);

    Widget figure(String label, Money amount, CrossAxisAlignment align) =>
        Column(
          crossAxisAlignment: align,
          children: [
            Text(label, style: textTheme.bodySmall),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              Formatters.price(amount),
              style: textTheme.bodyMedium!.tabular.copyWith(
                color: palette.textPrimary,
              ),
            ),
          ],
        );

    return Semantics(
      label:
          '$lowLabel ${Formatters.money(low)}, '
          '$highLabel ${Formatters.money(high)}',
      child: Column(
        children: [
          SizedBox(
            height: AppSizes.rangeMarker,
            width: double.infinity,
            child: CustomPaint(
              painter: _RangePainter(
                position: position,
                track: palette.divider,
                marker: palette.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              figure(lowLabel, low, CrossAxisAlignment.start),
              figure(highLabel, high, CrossAxisAlignment.end),
            ],
          ),
        ],
      ),
    );
  }
}

/// Rounded track with a downward triangle above it at [position] (0–1).
class _RangePainter extends CustomPainter {
  const _RangePainter({
    required this.position,
    required this.track,
    required this.marker,
  });

  final double position;
  final Color track;
  final Color marker;

  @override
  void paint(Canvas canvas, Size size) {
    const trackHeight = AppSizes.rangeTrack;
    const half = AppSizes.rangeMarker / 3;
    final top = size.height - trackHeight;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, top, size.width, trackHeight),
        const Radius.circular(trackHeight / 2),
      ),
      Paint()..color = track,
    );
    final x = half + (size.width - 2 * half) * position;
    canvas.drawPath(
      Path()
        ..moveTo(x - half, top - half - 2)
        ..lineTo(x + half, top - half - 2)
        ..lineTo(x, top - 2)
        ..close(),
      Paint()..color = marker,
    );
  }

  @override
  bool shouldRepaint(_RangePainter old) =>
      old.position != position || old.track != track || old.marker != marker;
}
