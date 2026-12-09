import '../../../core/money/money.dart';
import 'quote.dart';

/// Immutable snapshot of the latest [Quote] for every symbol.
///
/// Applying a packet of ticks is copy-on-write: symbols that did not change
/// keep the *same* [Quote] instance, so per-symbol selectors see no change and
/// their widgets don't rebuild.
final class QuoteBook {
  QuoteBook._(this._quotes);

  factory QuoteBook.initial({
    required Map<String, Money> previousCloses,
    required Map<String, Money> lastPrices,
    required DateTime at,
    Map<String, List<Money>> sessions = const {},
  }) {
    return QuoteBook._(
      Map.unmodifiable({
        for (final MapEntry(key: symbol, value: close)
            in previousCloses.entries)
          symbol: Quote.initial(
            symbol: symbol,
            previousClose: close,
            ltp: lastPrices[symbol] ?? close,
            at: at,
            session: sessions[symbol] ?? const [],
          ),
      }),
    );
  }

  final Map<String, Quote> _quotes;

  Iterable<String> get symbols => _quotes.keys;

  bool contains(String symbol) => _quotes.containsKey(symbol);

  Quote? operator [](String symbol) => _quotes[symbol];

  /// The quote for a symbol that must exist (all app symbols come from the
  /// catalog the feed is seeded with).
  Quote require(String symbol) {
    final quote = _quotes[symbol];
    if (quote == null) throw ArgumentError.value(symbol, 'symbol', 'unknown');
    return quote;
  }

  /// Returns a new book with [ticks] applied in order, or `this` when no
  /// price actually changed (so listeners aren't notified at all).
  QuoteBook apply(Iterable<PriceTick> ticks) {
    Map<String, Quote>? next;
    for (final tick in ticks) {
      final current = (next ?? _quotes)[tick.symbol];
      if (current == null) continue; // ignore symbols we don't track
      final updated = current.withTick(tick);
      if (identical(updated, current)) continue;
      (next ??= Map.of(_quotes))[tick.symbol] = updated;
    }
    return next == null ? this : QuoteBook._(Map.unmodifiable(next));
  }
}
