import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../market/application/market_providers.dart';
import '../../market/domain/exchange.dart';
import '../data/account_repository.dart';
import '../domain/order.dart';
import '../domain/trading_account.dart';

/// Thrown when an order executed in memory could not be saved. The account
/// is rolled back so memory and disk never disagree.
class OrderPersistenceException implements Exception {
  const OrderPersistenceException(this.cause);
  final Object cause;

  @override
  String toString() => 'OrderPersistenceException: $cause';
}

final accountProvider = NotifierProvider<AccountNotifier, TradingAccount>(
  AccountNotifier.new,
);

class AccountNotifier extends Notifier<TradingAccount> {
  int _sequence = 0;

  @override
  TradingAccount build() => ref.watch(accountRepositoryProvider).load();

  /// Executes a market order at [exchange]'s LTP *at this moment* and
  /// persists it.
  ///
  /// Throws `OrderRejection` for business-rule failures (re-checked here, as
  /// the price may have moved since the ticket last rendered) and
  /// [OrderPersistenceException] if saving fails.
  Future<Order> placeMarketOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
    Exchange exchange = Exchange.nse,
  }) async {
    final ltp =
        ref.read(quoteBookProvider).require(symbol).ltp +
        exchange.basisFor(symbol);
    final now = DateTime.now();
    final previous = state;
    final result = previous.execute(
      orderId: _nextOrderId(now),
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: ltp,
      at: now,
      maxOrders: AppConstants.maxStoredOrders,
      exchange: exchange,
    );

    // Apply optimistically so a second order can't execute against a stale
    // balance while this one is being written.
    state = result.account;
    try {
      await ref.read(accountRepositoryProvider).save(result.account);
    } on Object catch (error, stack) {
      debugPrint('Failed to persist order: $error\n$stack');
      if (identical(state, result.account)) state = previous;
      throw OrderPersistenceException(error);
    }
    return result.order;
  }

  /// Sortable, unique, human-readable id, e.g. `MI4Q7Z2K-03`.
  String _nextOrderId(DateTime now) {
    _sequence = (_sequence + 1) % 100;
    final stamp = now.microsecondsSinceEpoch.toRadixString(36).toUpperCase();
    return '$stamp-${_sequence.toString().padLeft(2, '0')}';
  }
}
