import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart' as widgets show debugOnRebuildDirtyWidget;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/theme/app_theme.dart';
import 'package:trading_app/features/market/data/stock_catalog.dart';
import 'package:trading_app/features/market/presentation/market_screen.dart';
import 'package:trading_app/features/market/presentation/widgets/quote_row.dart';
import 'package:trading_app/features/trading/domain/order.dart';
import 'package:trading_app/features/trading/presentation/order_ticket_screen.dart';

import '../../helpers/test_harness.dart';

void main() {
  Widget host(ProviderContainer container, Widget child) =>
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(theme: AppTheme.dark, home: child),
      );

  testWidgets('a tick rebuilds only the affected quote row', (tester) async {
    final h = createHarness(prices: StockCatalog.referencePrices);
    await tester.pumpWidget(host(h.container, const MarketScreen()));

    final rebuilt = <String>[];
    widgets.debugOnRebuildDirtyWidget = (element, _) {
      final widget = element.widget;
      if (widget is QuoteRow) rebuilt.add(widget.symbol);
    };
    addTearDown(() => widgets.debugOnRebuildDirtyWidget = null);

    h.feed.emit({'TCS': 301000});
    await tester.pump();

    expect(rebuilt, ['TCS']);
    expect(find.text('3,010.00'), findsOneWidget);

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
