import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/app/router/app_router.dart';
import 'package:trading_app/app/router/app_routes.dart';
import 'package:trading_app/core/constants/app_strings.dart';
import 'package:trading_app/features/market/data/stock_catalog.dart';

import 'package:trading_app/features/trading/application/account_notifier.dart';
import 'package:trading_app/features/trading/domain/order.dart';

import '../helpers/test_harness.dart';

void main() {
  double indicatorOf(WidgetTester tester, String label) => tester
      .widget<NavigationIndicator>(
        find.descendant(
          of: find.widgetWithText(NavigationDestination, label),
          matching: find.byType(NavigationIndicator),
        ),
      )
      .animation
      .value;

  testWidgets(
    'tab indicator jumps to a branch switched to while the shell was covered',
    (tester) async {
      // The whole app is mounted, so every catalog stock needs a price.
      final h = createHarness(prices: StockCatalog.referencePrices);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: h.container,
          child: const TradingApp(),
        ),
      );
      final router = h.container.read(appRouterProvider);

      router.go(AppRoutes.market);
      await tester.pumpAndSettle();
      expect(indicatorOf(tester, AppStrings.navMarket), 1);

      // The route a buy takes from Market: stock page, ticket, then the
      // ticket replaced by the confirmation, whose "View holdings" switches
      // branch while the shell is still hidden underneath.
      unawaited(router.push(AppRoutes.stock('TCS')));
      await tester.pumpAndSettle();
      unawaited(router.push(AppRoutes.ticket('TCS', fromStockPage: true)));
      await tester.pumpAndSettle();
      final order = await h.container
          .read(accountProvider.notifier)
          .placeMarketOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 1);
      unawaited(router.pushReplacement(AppRoutes.confirmation(order.id)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.viewHoldings));
      await tester.pump();

      // The bar is rebuilt already on the new tab rather than animating:
      // on Android an animation started in this frame left the old pill
      // painted.
      expect(indicatorOf(tester, AppStrings.navHoldings), 1);
      expect(indicatorOf(tester, AppStrings.navMarket), 0);

      await tester.pumpAndSettle();

      expect(indicatorOf(tester, AppStrings.navHoldings), 1);
      expect(indicatorOf(tester, AppStrings.navMarket), 0);

      // Stop the app's sampling timer before the test ends.
      await tester.pumpWidget(const SizedBox());
      h.container.dispose();
    },
  );
}
