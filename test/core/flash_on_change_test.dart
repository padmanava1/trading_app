import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart' as widgets show debugOnRebuildDirtyWidget;
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/theme/app_dimens.dart';
import 'package:trading_app/core/theme/app_palette.dart';
import 'package:trading_app/core/theme/app_theme.dart';
import 'package:trading_app/core/widgets/flash_on_change.dart';

void main() {
  Widget cell(Money value) => MaterialApp(
    theme: AppTheme.dark,
    home: Center(
      child: FlashOnChange(
        value: value,
        child: const SizedBox(width: 100, height: 40),
      ),
    ),
  );

  Color tintAt(WidgetTester tester) {
    final painter = tester
        .widget<CustomPaint>(
          find.descendant(
            of: find.byType(FlashOnChange),
            matching: find.byType(CustomPaint),
          ),
        )
        .painter!;
    final canvas = _RecordingCanvas();
    painter.paint(canvas, const Size(100, 40));
    return canvas.color ?? Colors.transparent;
  }

  testWidgets('flashes green on an up-move, red on a down-move, then fades', (
    tester,
  ) async {
    final palette = AppTheme.dark.extension<AppPalette>()!;
    await tester.pumpWidget(cell(const Money(10000)));
    expect(tintAt(tester).a, 0, reason: 'no flash on first build');

    await tester.pumpWidget(cell(const Money(10005)));
    expect(tintAt(tester), isSameColorAs(palette.profitFlash));

    await tester.pump(AppDurations.flash);
    expect(tintAt(tester).a, 0, reason: 'fully faded');

    await tester.pumpWidget(cell(const Money(10000)));
    expect(tintAt(tester), isSameColorAs(palette.lossFlash));
    await tester.pumpAndSettle();
  });

  testWidgets('the fade repaints without rebuilding anything', (tester) async {
    await tester.pumpWidget(cell(const Money(10000)));
    await tester.pumpWidget(cell(const Money(10005)));

    var rebuilds = 0;
    widgets.debugOnRebuildDirtyWidget = (_, _) => rebuilds++;
    addTearDown(() => widgets.debugOnRebuildDirtyWidget = null);

    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(rebuilds, 0);
    await tester.pumpAndSettle();
  });
}

/// Records the colour of the one shape the flash painter draws.
class _RecordingCanvas implements Canvas {
  Color? color;

  @override
  void drawRRect(RRect rrect, Paint paint) => color = paint.color;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
