import 'package:flutter/foundation.dart';

import '../../../core/money/money.dart';
import '../../trading/domain/holding.dart';

/// A holding marked to the current LTP.
@immutable
final class HoldingValuation {
  const HoldingValuation({required this.holding, required this.ltp});

  final Holding holding;
  final Money ltp;

  String get symbol => holding.symbol;
  int get quantity => holding.quantity;
  Money get invested => holding.invested;
  Money get averageCost => holding.averageCost;
  Money get currentValue => ltp * holding.quantity;
  Money get pnl => currentValue - holding.invested;
  double get pnlPercent => pnl.percentOf(holding.invested);

  @override
  bool operator ==(Object other) =>
      other is HoldingValuation && other.holding == holding && other.ltp == ltp;

  @override
  int get hashCode => Object.hash(holding, ltp);
}

/// Totals across all holdings. Built from the same valuations the rows show,
/// so the header always equals the sum of the rows.
@immutable
final class PortfolioSummary {
  const PortfolioSummary({
    required this.invested,
    required this.currentValue,
    required this.count,
  });

  factory PortfolioSummary.of(Iterable<HoldingValuation> valuations) {
    var invested = Money.zero;
    var current = Money.zero;
    var count = 0;
    for (final v in valuations) {
      invested += v.invested;
      current += v.currentValue;
      count++;
    }
    return PortfolioSummary(
      invested: invested,
      currentValue: current,
      count: count,
    );
  }

  final Money invested;
  final Money currentValue;
  final int count;

  Money get pnl => currentValue - invested;
  double get pnlPercent => pnl.percentOf(invested);

  @override
  bool operator ==(Object other) =>
      other is PortfolioSummary &&
      other.invested == invested &&
      other.currentValue == currentValue &&
      other.count == count;

  @override
  int get hashCode => Object.hash(invested, currentValue, count);
}

enum HoldingsSortField { pnl, symbol, currentValue }

@immutable
final class HoldingsSort {
  const HoldingsSort({required this.field, required this.descending});

  static const HoldingsSort initial = HoldingsSort(
    field: HoldingsSortField.pnl,
    descending: true,
  );

  final HoldingsSortField field;
  final bool descending;

  /// Natural direction when a field is first chosen: A→Z for symbols,
  /// largest first for amounts.
  static bool defaultDescending(HoldingsSortField field) =>
      field != HoldingsSortField.symbol;

  /// Orders valuations; ties fall back to symbol so the order is stable.
  List<String> apply(Iterable<HoldingValuation> valuations) {
    final sorted = valuations.toList()
      ..sort((a, b) {
        final primary = switch (field) {
          HoldingsSortField.pnl => a.pnl.compareTo(b.pnl),
          HoldingsSortField.currentValue => a.currentValue.compareTo(
            b.currentValue,
          ),
          HoldingsSortField.symbol => a.symbol.compareTo(b.symbol),
        };
        final directed = descending ? -primary : primary;
        return directed != 0 ? directed : a.symbol.compareTo(b.symbol);
      });
    return [for (final v in sorted) v.symbol];
  }

  @override
  bool operator ==(Object other) =>
      other is HoldingsSort &&
      other.field == field &&
      other.descending == descending;

  @override
  int get hashCode => Object.hash(field, descending);
}
