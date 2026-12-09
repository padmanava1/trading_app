import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/money/money.dart';
import '../domain/quote.dart';

/// Source of live prices. The app depends only on this contract; the mock
/// implementation could be swapped for a WebSocket feed without UI changes.
abstract interface class MarketFeed {
  /// Previous-close reference price per symbol (day change is measured from it).
  Map<String, Money> get previousCloses;

  /// Latest known price per symbol, so late subscribers start current.
  Map<String, Money> get lastPrices;

  /// Recent prices per symbol from before the stream started, oldest first,
  /// one per `FeedConstants.historySampleInterval`; each list ends at that
  /// symbol's [lastPrices] entry. Empty when the feed has no history.
  Map<String, List<Money>> get history;

  /// Broadcast stream of tick packets. Each packet is a batch of ticks that
  /// arrived within one broadcast interval, in arrival order.
  Stream<List<PriceTick>> get ticks;

  FeedConfig get config;

  void updateConfig(FeedConfig config);

  Future<void> dispose();
}

/// Runtime-tunable feed settings (exposed in the market screen's debug sheet).
@immutable
final class FeedConfig {
  const FeedConfig({
    this.ticksPerSecondPerStock = FeedConstants.defaultTicksPerSecondPerStock,
    this.isPaused = false,
  });

  final double ticksPerSecondPerStock;
  final bool isPaused;

  FeedConfig copyWith({double? ticksPerSecondPerStock, bool? isPaused}) {
    return FeedConfig(
      ticksPerSecondPerStock:
          ticksPerSecondPerStock ?? this.ticksPerSecondPerStock,
      isPaused: isPaused ?? this.isPaused,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FeedConfig &&
      other.ticksPerSecondPerStock == ticksPerSecondPerStock &&
      other.isPaused == isPaused;

  @override
  int get hashCode => Object.hash(ticksPerSecondPerStock, isPaused);
}
