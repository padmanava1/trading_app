import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../market/application/market_providers.dart';
import '../../trading/application/account_notifier.dart';
import '../domain/holding_valuation.dart';

/// Live valuation of one holding, or `null` if it isn't held.
///
/// Depends on this symbol's holding and quote only: a tick elsewhere
/// doesn't recompute it, and an unchanged result doesn't notify.
final holdingValuationProvider = Provider.family<HoldingValuation?, String>((
  ref,
  symbol,
) {
  final holding = ref.watch(
    accountProvider.select((account) => account.holdings[symbol]),
  );
  if (holding == null) return null;
  final ltp = ref.watch(quoteProvider(symbol).select((quote) => quote.ltp));
  return HoldingValuation(holding: holding, ltp: ltp);
});

/// Symbols currently held (changes only when an order changes holdings).
final heldSymbolsProvider = Provider<SymbolOrder>(
  (ref) => ref.watch(
    accountProvider.select(
      (account) => SymbolOrder(account.holdings.keys.toList()),
    ),
  ),
);

final holdingsSortProvider =
    NotifierProvider<HoldingsSortNotifier, HoldingsSort>(
      HoldingsSortNotifier.new,
    );

class HoldingsSortNotifier extends Notifier<HoldingsSort> {
  @override
  HoldingsSort build() => HoldingsSort.initial;

  /// Picking the active field flips direction; a new field uses its default.
  void select(HoldingsSortField field) {
    state = HoldingsSort(
      field: field,
      descending: field == state.field
          ? !state.descending
          : HoldingsSort.defaultDescending(field),
    );
  }
}

/// Display order of holding rows.
///
/// Wrapped in [SymbolOrder] (value equality) so the list widget rebuilds only
/// when the order actually changes — e.g. when a row crosses from loss to
/// gain under P&L sort — and not on every tick.
final sortedHoldingsProvider = Provider<SymbolOrder>((ref) {
  final sort = ref.watch(holdingsSortProvider);
  final symbols = ref.watch(heldSymbolsProvider);
  return SymbolOrder(sort.apply(_valuations(ref, symbols)));
});

final portfolioSummaryProvider = Provider<PortfolioSummary>((ref) {
  final symbols = ref.watch(heldSymbolsProvider);
  return PortfolioSummary.of(_valuations(ref, symbols));
});

List<HoldingValuation> _valuations(Ref ref, SymbolOrder symbols) => [
  for (final symbol in symbols.symbols)
    if (ref.watch(holdingValuationProvider(symbol)) case final valuation?)
      valuation,
];

@immutable
final class SymbolOrder {
  SymbolOrder(List<String> symbols) : symbols = List.unmodifiable(symbols);

  final List<String> symbols;

  int get length => symbols.length;
  bool get isEmpty => symbols.isEmpty;
  String operator [](int index) => symbols[index];

  @override
  bool operator ==(Object other) =>
      other is SymbolOrder && listEquals(other.symbols, symbols);

  @override
  int get hashCode => Object.hashAll(symbols);
}
