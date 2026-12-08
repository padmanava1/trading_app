import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/money/money.dart';
import '../../../core/storage/key_value_store.dart';
import '../../market/data/stock_catalog.dart';
import '../domain/holding.dart';
import '../domain/order.dart';
import '../domain/trading_account.dart';

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(ref.watch(keyValueStoreProvider)),
);

/// Persists wallet balance, holdings and order history.
class AccountRepository {
  const AccountRepository(this._store);

  final KeyValueStore _store;

  /// Loads the saved account, falling back to a fresh one for any missing or
  /// unreadable part so a bad write never bricks the app.
  TradingAccount load() {
    final cash = _decode(
      StorageKeys.walletBalance,
      (json) => Money(json as int),
      AppConstants.initialWalletBalance,
    );
    final holdings = _decode(
      StorageKeys.holdings,
      (json) => {
        for (final item in (json as List<dynamic>).cast<Map<String, dynamic>>())
          if (StockCatalog.contains(item['symbol'] as String))
            item['symbol'] as String: Holding.fromJson(item),
      },
      <String, Holding>{},
    );
    final orders = _decode(
      StorageKeys.orders,
      (json) => [
        for (final item in (json as List<dynamic>).cast<Map<String, dynamic>>())
          Order.fromJson(item),
      ],
      <Order>[],
    );
    return TradingAccount(cash: cash, holdings: holdings, orders: orders);
  }

  /// Writes all three parts in a single store operation.
  Future<void> save(TradingAccount account) {
    return _store.writeAll({
      StorageKeys.walletBalance: jsonEncode(account.cash.paise),
      StorageKeys.holdings: jsonEncode([
        for (final holding in account.holdings.values) holding.toJson(),
      ]),
      StorageKeys.orders: jsonEncode([
        for (final order in account.orders) order.toJson(),
      ]),
    });
  }

  T _decode<T>(String key, T Function(Object? json) parse, T fallback) {
    final raw = _store.read(key);
    if (raw == null) return fallback;
    try {
      return parse(jsonDecode(raw));
    } on Object catch (error) {
      debugPrint('Discarding unreadable "$key": $error');
      return fallback;
    }
  }
}
