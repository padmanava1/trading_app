import 'package:flutter/material.dart';

import '../money/money.dart';
import '../theme/app_dimens.dart';
import '../theme/app_palette.dart';

/// Briefly tints its background green (up) or red (down) whenever [value]
/// changes, then fades out.
///
/// The fade runs entirely in paint: the animation repaints a background
/// [CustomPaint] behind a [RepaintBoundary] and rebuilds nothing, so a
/// flashing cell costs no build or layout per frame and never repaints its
/// neighbours. Tickers pause automatically when the route is offstage.
class FlashOnChange extends StatefulWidget {
  const FlashOnChange({
    super.key,
    required this.value,
    required this.child,
    this.borderRadius = BorderRadius.zero,
  });

  final Money value;
  final Widget child;
  final BorderRadius borderRadius;

  @override
  State<FlashOnChange> createState() => _FlashOnChangeState();
}

class _FlashOnChangeState extends State<FlashOnChange>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDurations.flash,
    value: 1, // start fully faded: no flash on first build
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  Color _flashColor = Colors.transparent;

  @override
  void didUpdateWidget(FlashOnChange oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == oldWidget.value) return;
    final palette = context.palette;
    _flashColor = widget.value > oldWidget.value
        ? palette.profitFlash
        : palette.lossFlash;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _FlashPainter(
          fade: _fade,
          color: _flashColor,
          borderRadius: widget.borderRadius,
        ),
        child: widget.child,
      ),
    );
  }
}

class _FlashPainter extends CustomPainter {
  _FlashPainter({
    required this.fade,
    required this.color,
    required this.borderRadius,
  }) : super(repaint: fade);

  final Animation<double> fade;
  final Color color;
  final BorderRadius borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final tint = Color.lerp(color, Colors.transparent, fade.value)!;
    if (tint.a == 0) return;
    canvas.drawRRect(
      borderRadius.toRRect(Offset.zero & size),
      Paint()..color = tint,
    );
  }

  @override
  bool shouldRepaint(_FlashPainter old) =>
      old.color != color || old.borderRadius != borderRadius;
}
