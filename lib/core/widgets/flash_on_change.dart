import 'package:flutter/material.dart';

import '../money/money.dart';
import '../theme/app_dimens.dart';
import '../theme/app_palette.dart';

/// Briefly tints its background green (up) or red (down) whenever [value]
/// changes, then fades out.
///
/// The animation is isolated behind a [RepaintBoundary] and drives only a
/// [ColoredBox] repaint, so a flashing cell never re-lays-out or repaints its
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
      child: AnimatedBuilder(
        animation: _fade,
        builder: (context, child) => DecoratedBox(
          decoration: BoxDecoration(
            color: Color.lerp(_flashColor, Colors.transparent, _fade.value),
            borderRadius: widget.borderRadius,
          ),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
