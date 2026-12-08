import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../market/data/stock_catalog.dart';
import '../data/watchlist_repository.dart';
import '../domain/watchlist.dart';

@immutable
final class WatchlistsState {
  WatchlistsState({required List<Watchlist> watchlists, this.selectedId})
    : watchlists = List.unmodifiable(watchlists);

  final List<Watchlist> watchlists;
  final String? selectedId;

  /// The selected list, falling back to the first one.
  Watchlist? get selected {
    for (final list in watchlists) {
      if (list.id == selectedId) return list;
    }
    return watchlists.isEmpty ? null : watchlists.first;
  }

  bool get canCreate => watchlists.length < AppConstants.maxWatchlists;

  WatchlistsState copyWith({List<Watchlist>? watchlists, String? selectedId}) =>
      WatchlistsState(
        watchlists: watchlists ?? this.watchlists,
        selectedId: selectedId ?? this.selectedId,
      );
}

final watchlistsProvider =
    NotifierProvider<WatchlistsNotifier, WatchlistsState>(
      WatchlistsNotifier.new,
    );

/// Owns all watchlist mutations. Every change is applied immutably and then
/// persisted, so the UI updates instantly and the disk follows.
class WatchlistsNotifier extends Notifier<WatchlistsState> {
  int _idSeed = 0;

  @override
  WatchlistsState build() {
    final saved = ref.watch(watchlistRepositoryProvider).load();
    if (saved != null) return WatchlistsState(watchlists: saved);

    // First launch: seed one list so the app isn't empty on open.
    final seeded = [
      Watchlist(
        id: _newId(),
        name: AppConstants.defaultWatchlistName,
        symbols: AppConstants.defaultWatchlistSymbols,
      ),
    ];
    _persist(seeded);
    return WatchlistsState(watchlists: seeded);
  }

  WatchlistNameError? validateName(String name, {String? excludingId}) =>
      WatchlistRules.validateName(
        name,
        state.watchlists,
        excludingId: excludingId,
      );

  void select(String id) => state = state.copyWith(selectedId: id);

  /// Creates and selects a list. Returns false if the name is invalid or the
  /// limit is reached (the UI validates first, so this is a safety net).
  bool create(String name) {
    if (!state.canCreate || validateName(name) != null) return false;
    final list = Watchlist(id: _newId(), name: name.trim(), symbols: const []);
    _update([...state.watchlists, list], selectedId: list.id);
    return true;
  }

  bool rename(String id, String name) {
    if (validateName(name, excludingId: id) != null) return false;
    _updateList(id, (list) => list.copyWith(name: name.trim()));
    return true;
  }

  /// Deletes a list. If it was selected, selection falls back to the first
  /// remaining list (see [WatchlistsState.selected]).
  void delete(String id) =>
      _update([...state.watchlists]..removeWhere((list) => list.id == id));

  /// Replaces the list's membership with [symbols], keeping the user's order
  /// for symbols already present and appending new ones in catalog order.
  void setSymbols(String id, Set<String> symbols) {
    _updateList(id, (list) {
      final kept = list.symbols.where(symbols.contains);
      final added = StockCatalog.symbols.where(
        (s) => symbols.contains(s) && !list.symbols.contains(s),
      );
      return list.copyWith(symbols: [...kept, ...added]);
    });
  }

  /// Removes [symbol] and returns its former index (for undo), or -1.
  int removeSymbol(String id, String symbol) {
    var index = -1;
    _updateList(id, (list) {
      index = list.symbols.indexOf(symbol);
      if (index < 0) return list;
      return list.copyWith(symbols: [...list.symbols]..removeAt(index));
    });
    return index;
  }

  void insertSymbol(String id, String symbol, int index) {
    _updateList(id, (list) {
      if (list.symbols.contains(symbol) || !StockCatalog.contains(symbol)) {
        return list;
      }
      final at = index.clamp(0, list.symbols.length);
      return list.copyWith(symbols: [...list.symbols]..insert(at, symbol));
    });
  }

  /// Moves a row. Indices follow [ReorderableListView.onReorder] semantics
  /// (`newIndex` is computed before removal).
  void reorder(String id, int oldIndex, int newIndex) {
    _updateList(id, (list) {
      if (oldIndex < 0 || oldIndex >= list.symbols.length) return list;
      final target = newIndex > oldIndex ? newIndex - 1 : newIndex;
      if (target == oldIndex) return list;
      final symbols = [...list.symbols];
      final moved = symbols.removeAt(oldIndex);
      symbols.insert(target.clamp(0, symbols.length), moved);
      return list.copyWith(symbols: symbols);
    });
  }

  void _updateList(String id, Watchlist Function(Watchlist list) change) {
    final index = state.watchlists.indexWhere((list) => list.id == id);
    if (index < 0) return;
    final current = state.watchlists[index];
    final updated = change(current);
    if (updated == current) return;
    _update([...state.watchlists]..[index] = updated);
  }

  void _update(List<Watchlist> watchlists, {String? selectedId}) {
    state = WatchlistsState(
      watchlists: watchlists,
      selectedId: selectedId ?? state.selectedId,
    );
    _persist(watchlists);
  }

  void _persist(List<Watchlist> watchlists) {
    unawaited(
      ref.read(watchlistRepositoryProvider).save(watchlists).catchError((
        Object error,
        StackTrace stack,
      ) {
        debugPrint('Failed to save watchlists: $error\n$stack');
      }),
    );
  }

  String _newId() =>
      'wl_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}_${_idSeed++}';
}
