import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart' as widgets show debugOnRebuildDirtyWidget;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/theme/app_theme.dart';
import 'package:trading_app/features/market/data/stock_catalog.dart';
import 'package:trading_app/features/market/presentation/market_screen.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_row.dart';
import 'package:trading_app/features/market/presentation/widgets/sparkline.dart';
import 'package:trading_app/features/trading/domain/order.dart';
import 'package:trading_app/features/trading/presentation/order_ticket_screen.dart';

import '../../helpers/test_harness.dart';

void main() {
  Widget host(ProviderContainer container, Widget child) =>
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: AppTheme.dark, home: child),
      );

  testWidgets('a tick rebuilds only the affected price cell', (tester) async {
    final h = createHarness(prices: StockCatalog.referencePrices);
    await tester.pumpWidget(host(h.container, const MarketScreen()));

    final rebuilt = <String>[];
    widgets.debugOnRebuildDirtyWidget = (element, _) {
      switch (element.widget) {
        case QuotePriceCell(:final symbol):
          rebuilt.add('cell $symbol');
        case QuoteRow(:final symbol):
          rebuilt.add('row $symbol');
        case Sparkline(:final symbol):
          rebuilt.add('sparkline $symbol');
      }
    };
    addTearDown(() => widgets.debugOnRebuildDirtyWidget = null);

    // TCS closes at ₹3,050: an up-tick first, so the day is in the green.
    h.feed.emit({'TCS': 306000});
    await tester.pump();
    rebuilt.clear();

    h.feed.emit({'TCS': 307000});
    await tester.pump();

    // Not the row, and not its sparkline (which follows sampled history).
    expect(rebuilt, ['cell TCS']);
    expect(find.text('3,070.00'), findsOneWidget);

    // The row (and sparkline colour) changes only when the day's change
    // flips sign.
    rebuilt.clear();
    h.feed.emit({'TCS': 304000});
    await tester.pump();
    expect(rebuilt, containsAll(['row TCS', 'sparkline TCS', 'cell TCS']));

    await tester.pumpAndSettle(); // let the flash animation finish
    h.container.dispose();
  });

  testWidgets('ticket validates quantity inline and tracks LTP', (
    tester,
  ) async {
    final h = createHarness();
    await tester.pumpWidget(
      host(
        h.container,
        const OrderTicketScreen(symbol: 'TCS', initialSide: OrderSide.buy),
      ),
    );

    Finder submit() => find.widgetWithText(FilledButton, 'Buy TCS');
    bool submitEnabled() =>
        tester.widget<FilledButton>(submit()).onPressed != null;
    expect(submitEnabled(), isTrue);

    for (final (input, message) in [
      ('-2', 'Quantity must be greater than zero'),
      ('0', 'Quantity must be greater than zero'),
      ('2.5', 'Quantity must be a whole number'),
    ]) {
      await tester.enterText(find.byType(TextField), input);
      await tester.pump();
      expect(find.text(message), findsOneWidget);
      expect(submitEnabled(), isFalse);
    }

    await tester.enterText(find.byType(TextField), '2');
    h.feed.emit({'TCS': 310000});
    await tester.pump();
    expect(find.text('₹6,200.00'), findsOneWidget); // 2 × ₹3,100 live
    expect(submitEnabled(), isTrue);

    await tester.pumpAndSettle();
    h.container.dispose();
  });
}
