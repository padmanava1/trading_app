import 'dart:async';
import 'dart:math' as math;

import '../../../core/constants/app_constants.dart';
import '../../../core/money/money.dart';
import '../domain/quote.dart';
import 'market_feed.dart';

/// Simulated exchange feed.
///
/// Price model: each tick is a mean-reverting random walk step on one
/// randomly chosen symbol, quantised to the ₹0.05 tick size and clamped to a
/// ±10% circuit band around the previous close.
///
/// Delivery model: ticks are generated at `ticksPerSecondPerStock × symbols`
/// per second (fractional rates are carried over between packets) and
/// broadcast in packets every [packetInterval]. Consumers therefore receive at
/// most `1s / packetInterval` events per second no matter how high the tick
/// rate goes, which keeps the UI work bounded under stress.
///
/// History model: with [historyLength] > 0 the same walk is first run
/// forward for that many sample intervals at the configured rate, so charts
/// open with a plausible recent past that ends exactly at the first LTP.
///
/// The timer runs only while someone is listening and the feed isn't paused.
final class MockMarketFeed implements MarketFeed {
  MockMarketFeed({
    required Map<String, Money> previousCloses,
    FeedConfig config = const FeedConfig(),
    this.packetInterval = FeedConstants.packetInterval,
    int historyLength = 0,
    math.Random? random,
    DateTime Function()? clock,
  }) : assert(previousCloses.isNotEmpty, 'Feed needs at least one symbol'),
       _previousCloses = Map.unmodifiable(previousCloses),
       _lastPrices = Map.of(previousCloses),
       _symbols = List.unmodifiable(previousCloses.keys),
       _config = config,
       _random = random ?? math.Random(),
       _clock = clock ?? DateTime.now {
    for (final MapEntry(key: symbol, value: close) in previousCloses.entries) {
      _lowerCircuit[symbol] = _roundToTick(
        close.paise * (1 - FeedConstants.circuitBand),
        ceil: true,
      );
      _upperCircuit[symbol] = _roundToTick(
        close.paise * (1 + FeedConstants.circuitBand),
        floor: true,
      );
    }
    _history = _backfill(historyLength);
  }

  final Duration packetInterval;
  final Map<String, Money> _previousCloses;
  final Map<String, Money> _lastPrices;
  final List<String> _symbols;
  final Map<String, int> _lowerCircuit = {};
  final Map<String, int> _upperCircuit = {};
  final math.Random _random;
  final DateTime Function() _clock;

  late final StreamController<List<PriceTick>> _controller =
      StreamController<List<PriceTick>>.broadcast(
        onListen: _syncTimer,
        onCancel: _syncTimer,
      );

  late final Map<String, List<Money>> _history;
  FeedConfig _config;
  Timer? _timer;
  double _carry = 0;
  bool _disposed = false;

  @override
  Map<String, Money> get previousCloses => _previousCloses;

  @override
  Map<String, Money> get lastPrices => Map.unmodifiable(_lastPrices);

  @override
  Map<String, List<Money>> get history => _history;

  @override
  Stream<List<PriceTick>> get ticks => _controller.stream;

  @override
  FeedConfig get config => _config;

  @override
  void updateConfig(FeedConfig config) {
    if (_disposed || config == _config) return;
    _config = config;
    _syncTimer();
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _syncTimer();
    await _controller.close();
  }

  void _syncTimer() {
    final shouldRun =
        !_disposed && !_config.isPaused && _controller.hasListener;
    if (shouldRun && _timer == null) {
      _timer = Timer.periodic(packetInterval, (_) => _emitPacket());
    } else if (!shouldRun && _timer != null) {
      _timer!.cancel();
      _timer = null;
      _carry = 0;
    }
  }

  void _emitPacket() {
    final ticksPerPacket =
        _config.ticksPerSecondPerStock *
        _symbols.length *
        packetInterval.inMicroseconds /
        Duration.microsecondsPerSecond;
    final expected = ticksPerPacket + _carry;
    final count = expected.floor();
    _carry = expected - count;
    if (count == 0) return;

    final now = _clock();
    final packet = List<PriceTick>.generate(
      count,
      (_) => _nextTick(_symbols[_random.nextInt(_symbols.length)], now),
      growable: false,
    );
    _controller.add(packet);
  }

  /// Walks every symbol forward [samples] sample intervals and records the
  /// price at the end of each one.
  Map<String, List<Money>> _backfill(int samples) {
    if (samples <= 0) return const {};
    final ticksPerSample = math.max(
      1,
      (_config.ticksPerSecondPerStock *
              FeedConstants.historySampleInterval.inMicroseconds /
              Duration.microsecondsPerSecond)
          .round(),
    );
    final epoch = _clock();
    final history = <String, List<Money>>{};
    for (final symbol in _symbols) {
      final samplesOut = <Money>[];
      for (var i = 0; i < samples; i++) {
        for (var t = 0; t < ticksPerSample; t++) {
          _nextTick(symbol, epoch);
        }
        samplesOut.add(_lastPrices[symbol]!);
      }
      history[symbol] = List.unmodifiable(samplesOut);
    }
    return Map.unmodifiable(history);
  }

  PriceTick _nextTick(String symbol, DateTime now) {
    final last = _lastPrices[symbol]!.paise;
    final reference = _previousCloses[symbol]!.paise;
    final reversion =
        FeedConstants.meanReversion * (reference - last) / reference;
    final shock = FeedConstants.tickVolatility * _gaussian();
    final raw = last * (1 + reversion + shock);
    final next = _roundToTick(
      raw,
    ).clamp(_lowerCircuit[symbol]!, _upperCircuit[symbol]!);
    final price = Money(next);
    _lastPrices[symbol] = price;
    return PriceTick(symbol: symbol, price: price, timestamp: now);
  }

  /// Standard normal sample (Box–Muller).
  double _gaussian() {
    final u1 = 1.0 - _random.nextDouble(); // (0, 1], avoids log(0)
    final u2 = _random.nextDouble();
    return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
  }

  static int _roundToTick(
    double paise, {
    bool ceil = false,
    bool floor = false,
  }) {
    const tick = FeedConstants.tickSizePaise;
    final steps = paise / tick;
    final rounded = ceil
        ? steps.ceil()
        : floor
        ? steps.floor()
        : steps.round();
    return math.max(tick, rounded * tick);
  }
}
