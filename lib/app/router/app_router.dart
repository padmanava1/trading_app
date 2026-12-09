import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_strings.dart';
import '../../core/widgets/empty_state.dart';
import '../../features/market/data/stock_catalog.dart';
import '../../features/market/domain/exchange.dart';
import '../../features/market/presentation/market_screen.dart';
import '../../features/portfolio/presentation/holdings_screen.dart';
import '../../features/stock/presentation/stock_detail_screen.dart';
import '../../features/trading/domain/order.dart';
import '../../features/trading/presentation/order_confirmation_screen.dart';
import '../../features/trading/presentation/order_ticket_screen.dart';
import '../../features/trading/presentation/orders_screen.dart';
import '../../features/watchlist/presentation/watchlist_screen.dart';
import '../shell/app_shell.dart';
import 'app_routes.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.watchlist,
    errorBuilder: (_, _) => const _NotFoundScreen(AppStrings.pageNotFound),
    routes: [
      // Tabs keep their state (scroll position, etc.) in an IndexedStack.
      // Offstage tabs have tickers disabled, and Riverpod pauses their
      // listeners, so hidden screens do no per-tick work and show current
      // prices the moment they're visible again.
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          _branch(AppRoutes.watchlist, const WatchlistScreen()),
          _branch(AppRoutes.market, const MarketScreen()),
          _branch(AppRoutes.holdings, const HoldingsScreen()),
          _branch(AppRoutes.orders, const OrdersScreen()),
        ],
      ),
      GoRoute(
        path: AppRoutes.stockPath,
        builder: (_, state) {
          final symbol = state.pathParameters[AppRoutes.symbolParam] ?? '';
          if (!StockCatalog.contains(symbol)) {
            return const _NotFoundScreen(AppStrings.unknownStock);
          }
          return StockDetailScreen(
            symbol: symbol,
            initialExchange: Exchange.parse(
              state.uri.queryParameters[AppRoutes.exchangeParam],
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.ticketPath,
        builder: (_, state) {
          final symbol = state.pathParameters[AppRoutes.symbolParam] ?? '';
          if (!StockCatalog.contains(symbol)) {
            return const _NotFoundScreen(AppStrings.unknownStock);
          }
          return OrderTicketScreen(
            symbol: symbol,
            initialSide: OrderSide.parse(
              state.uri.queryParameters[AppRoutes.sideParam],
            ),
            initialExchange: Exchange.parse(
              state.uri.queryParameters[AppRoutes.exchangeParam],
            ),
            showOverviewLink:
                state.uri.queryParameters[AppRoutes.sourceParam] !=
                AppRoutes.fromStockPage,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.confirmationPath,
        builder: (_, state) => OrderConfirmationScreen(
          orderId: state.pathParameters[AppRoutes.orderIdParam] ?? '',
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

StatefulShellBranch _branch(String path, Widget screen) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (_, _) => screen)],
);

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: EmptyState(
        icon: Icons.search_off_rounded,
        title: title,
        message: AppStrings.somethingWentWrong,
      ),
    );
  }
}
