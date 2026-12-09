import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/theme/app_theme.dart';
import 'package:trading_app/core/utils/formatters.dart';
import 'package:trading_app/features/market/domain/exchange.dart';
import 'package:trading_app/features/stock/presentation/stock_detail_screen.dart';
import 'package:trading_app/features/trading/application/account_notifier.dart';
import 'package:trading_app/features/trading/domain/order.dart';

import '../../helpers/test_harness.dart';

void main() {
  Future<({ProviderContainer container, FakeMarketFeed feed})> pumpPage(
    WidgetTester tester, {
    bool holdTcs = false,
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final h = createHarness();
    if (holdTcs) {
      await h.container
          .read(accountProvider.notifier)
          .placeMarketOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 4);
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const StockDetailScreen(symbol: 'TCS'),
        ),
      ),
    );
    return (container: h.container, feed: h.feed);
  }

  testWidgets('shows live price, ranges and switches exchange', (
    tester,
  ) async {
    final h = await pumpPage(tester);
    expect(find.text('₹3,000.00'), findsOneWidget);
    expect(find.text('Today'), findsWidgets);

    h.feed.emit({'TCS': 301000});
    await tester.pump();
    expect(find.text('₹3,010.00'), findsOneWidget);

    await tester.tap(find.text('1Y'));
    await tester.pump();
    expect(find.text('Past year'), findsWidgets);

    await tester.tap(find.text('BSE'));
    await tester.pump();
    final bse = const Money(301000) + Exchange.bse.basisFor('TCS');
    expect(find.text(Formatters.money(bse)), findsOneWidget);

    // Position card only appears when the stock is held.
    expect(find.text('Your investment'), findsNothing);
    await tester.pumpAndSettle();
    h.container.dispose();
  });

  testWidgets('shows the position and fundamentals when held', (tester) async {
    final h = await pumpPage(tester, holdTcs: true);
    await tester.scrollUntilVisible(find.text('Your investment'), 200);
    expect(find.text('Your investment'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Market cap'), 200);
    expect(find.text('P/E ratio'), findsOneWidget);
    expect(find.text('Sell'), findsOneWidget);
    expect(find.text('Buy'), findsOneWidget);
    await tester.pumpAndSettle();
    h.container.dispose();
  });
}
