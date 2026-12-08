import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';

/// A named, ordered list of symbols.
@immutable
final class Watchlist {
  Watchlist({
    required this.id,
    required this.name,
    required List<String> symbols,
  }) : symbols = List.unmodifiable(symbols);

  factory Watchlist.fromJson(Map<String, dynamic> json) => Watchlist(
    id: json['id'] as String,
    name: json['name'] as String,
    symbols: (json['symbols'] as List<dynamic>).cast<String>(),
  );

  final String id;
  final String name;
  final List<String> symbols;

  Watchlist copyWith({String? name, List<String>? symbols}) => Watchlist(
    id: id,
    name: name ?? this.name,
    symbols: symbols ?? this.symbols,
  );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'symbols': symbols};

  @override
  bool operator ==(Object other) =>
      other is Watchlist &&
      other.id == id &&
      other.name == name &&
      listEquals(other.symbols, symbols);

  @override
  int get hashCode => Object.hash(id, name, Object.hashAll(symbols));
}

enum WatchlistNameError { empty, tooLong, duplicate }

abstract final class WatchlistRules {
  /// Validates a (trimmed) name against existing lists. Pass [excludingId]
  /// when renaming so a list doesn't clash with its own current name.
  static WatchlistNameError? validateName(
    String name,
    Iterable<Watchlist> existing, {
    String? excludingId,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return WatchlistNameError.empty;
    if (trimmed.length > AppConstants.maxWatchlistNameLength) {
      return WatchlistNameError.tooLong;
    }
    final lower = trimmed.toLowerCase();
    final clash = existing.any(
      (w) => w.id != excludingId && w.name.toLowerCase() == lower,
    );
    return clash ? WatchlistNameError.duplicate : null;
  }
}
