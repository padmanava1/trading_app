import '../../features/trading/domain/order.dart';

/// Route paths and typed location builders. Widgets navigate via these
/// helpers instead of hand-writing paths.
abstract final class AppRoutes {
  static const String watchlist = '/watchlist';
  static const String market = '/market';
  static const String holdings = '/holdings';
  static const String orders = '/orders';

  static const String ticketPath = '/trade/:symbol';
  static const String confirmationPath = '/order/:orderId';

  static const String symbolParam = 'symbol';
  static const String sideParam = 'side';
  static const String orderIdParam = 'orderId';

  static String ticket(String symbol, {OrderSide side = OrderSide.buy}) => Uri(
    path: '/trade/${Uri.encodeComponent(symbol)}',
    queryParameters: {sideParam: side.name},
  ).toString();

  static String confirmation(String orderId) =>
      '/order/${Uri.encodeComponent(orderId)}';
}
