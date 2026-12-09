import '../money/money.dart';

/// App-wide business constants. Anything tunable lives here, not inline.
abstract final class AppConstants {
  /// Opening wallet balance on first launch: ₹10,00,000.00.
  static const Money initialWalletBalance = Money.rupees(1000000);

  /// Upper bound per order; keeps `qty × price` far from int overflow and
  /// mirrors exchange freeze-quantity limits.
  static const int maxOrderQuantity = 100000;

  /// Order history kept on disk / in memory (oldest dropped first).
  static const int maxStoredOrders = 500;

  /// Allocation chart names at most this many holdings (one per categorical
  /// chart colour); the rest fold into a neutral "Other" slice.
  static const int maxNamedAllocationSlices = 5;

  static const int maxWatchlists = 10;
  static const int maxWatchlistNameLength = 24;
  static const String defaultWatchlistName = 'My Watchlist';
  static const List<String> defaultWatchlistSymbols = [
    'RELIANCE',
    'TCS',
    'INFY',
    'HDFCBANK',
    'ICICIBANK',
  ];
}

/// Mock market-feed tuning. See `MockMarketFeed` for how these are used.
abstract final class FeedConstants {
  /// Default ticks per second, per stock (10 stocks → 20 ticks/s overall).
  static const double defaultTicksPerSecondPerStock = 2;
  static const double minTicksPerSecondPerStock = 0.5;

  /// Stress ceiling: 20/s/stock = 200 ticks/s across the market.
  static const double maxTicksPerSecondPerStock = 20;
  static const List<double> presets = [1, 5, 10, 20];

  /// The feed batches ticks into packets at this cadence (like an exchange
  /// broadcast). It caps state updates at 20/s regardless of tick rate, which
  /// is what keeps the UI smooth under load.
  static const Duration packetInterval = Duration(milliseconds: 50);

  /// NSE tick size: prices move in multiples of ₹0.05.
  static const int tickSizePaise = 5;

  /// Per-tick volatility (std-dev as a fraction of price).
  static const double tickVolatility = 0.0003;

  /// Pull towards the reference price so a session doesn't drift away.
  /// Weak enough that the day trends (half-life ≈ 1,400 ticks, ~12 min at
  /// the default rate) while typical deviation stays near
  /// `tickVolatility / √(2 × meanReversion)` ≈ 1%.
  static const double meanReversion = 0.0005;

  /// Daily circuit band around previous close (±10%).
  static const double circuitBand = 0.10;

  /// The 1D chart samples every symbol's LTP at this cadence (independent of
  /// the tick rate, so chart work stays constant under stress).
  static const Duration historySampleInterval = Duration(seconds: 15);

  /// Samples kept per symbol: one full NSE session (375 min) at 15 s.
  static const int historyLength = 1500;

  /// On launch the feed backfills this much of today's session (2 h), so
  /// the 1D chart and today's open / high / low are meaningful at once.
  static const int sessionBackfillSamples = 480;
}

/// Keys used in the persistent key-value store.
abstract final class StorageKeys {
  static const String boxName = 'trading_app';
  static const String watchlists = 'watchlists';
  static const String walletBalance = 'wallet_balance';
  static const String holdings = 'holdings';
  static const String orders = 'orders';
}
