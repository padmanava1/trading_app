import 'dart:math' as math;

import '../../../core/constants/app_constants.dart';
import '../../../core/money/money.dart';

/// Exchange price rules shared by the feed (which enforces them) and the UI
/// (which displays them): the ₹0.05 tick grid and the daily circuit band.
abstract final class PriceBand {
  /// Lowest price allowed today: previous close − 10%, rounded up to a tick.
  static Money lowerCircuit(Money previousClose) => Money(
    roundToTick(
      previousClose.paise * (1 - FeedConstants.circuitBand),
      mode: TickRounding.up,
    ),
  );

  /// Highest price allowed today: previous close + 10%, rounded down.
  static Money upperCircuit(Money previousClose) => Money(
    roundToTick(
      previousClose.paise * (1 + FeedConstants.circuitBand),
      mode: TickRounding.down,
    ),
  );

  /// Snaps a raw price in paise to the tick grid (never below one tick).
  static int roundToTick(
    double paise, {
    TickRounding mode = TickRounding.nearest,
  }) {
    const tick = FeedConstants.tickSizePaise;
    final steps = paise / tick;
    final rounded = switch (mode) {
      TickRounding.nearest => steps.round(),
      TickRounding.up => steps.ceil(),
      TickRounding.down => steps.floor(),
    };
    return math.max(tick, rounded * tick);
  }
}

enum TickRounding { nearest, up, down }
