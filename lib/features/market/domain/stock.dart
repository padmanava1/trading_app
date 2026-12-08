import 'package:flutter/foundation.dart';

/// A tradable instrument (static reference data).
@immutable
final class Stock {
  const Stock({required this.symbol, required this.name});

  final String symbol;
  final String name;

  @override
  bool operator ==(Object other) => other is Stock && other.symbol == symbol;

  @override
  int get hashCode => symbol.hashCode;

  @override
  String toString() => 'Stock($symbol)';
}
