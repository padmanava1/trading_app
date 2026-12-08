import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/storage/key_value_store.dart';
import '../../market/data/stock_catalog.dart';
import '../domain/watchlist.dart';

final watchlistRepositoryProvider = Provider<WatchlistRepository>(
  (ref) => WatchlistRepository(ref.watch(keyValueStoreProvider)),
);

class WatchlistRepository {
  const WatchlistRepository(this._store);

  final KeyValueStore _store;

  /// Saved watchlists, or `null` on first launch (nothing saved yet).
  ///
  /// Unknown or duplicate symbols are dropped so stale data can never point
  /// a row at a price that doesn't exist.
  List<Watchlist>? load() {
    final raw = _store.read(StorageKeys.watchlists);
    if (raw == null) return null;
    try {
      final items = (jsonDecode(raw) as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(Watchlist.fromJson);
      return [
        for (final list in items)
          list.copyWith(
            symbols: list.symbols.where(StockCatalog.contains).toSet().toList(),
          ),
      ];
    } on Object catch (error) {
      debugPrint('Discarding unreadable watchlists: $error');
      return null;
    }
  }

  Future<void> save(List<Watchlist> watchlists) => _store.write(
    StorageKeys.watchlists,
    jsonEncode([for (final list in watchlists) list.toJson()]),
  );
}
