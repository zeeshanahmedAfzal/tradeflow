import 'dart:async';
import 'dart:math';

import '../models/price_tick.dart';
import '../models/stock.dart';

class MarketFeedConfig {
  const MarketFeedConfig({
    this.interval = const Duration(seconds: 1),
    this.maxMoveBasisPoints = 16,
    this.historyLimit = 60,
  });

  static const normal = MarketFeedConfig();
  static const stress = MarketFeedConfig(
    interval: Duration(milliseconds: 200),
    maxMoveBasisPoints: 8,
  );

  final Duration interval;
  final int maxMoveBasisPoints;
  final int historyLimit;
}

/// Schedules mock ticks without storing a second copy of the current prices.
class MockMarketFeed {
  MockMarketFeed({
    this.config = MarketFeedConfig.normal,
    Random? random,
  }) : _random = random ?? Random() {
    if (config.interval.inMilliseconds < 1) {
      throw ArgumentError.value(
          config.interval, 'interval', 'Must be at least 1 ms');
    }
    RangeError.checkValueInInterval(
      config.maxMoveBasisPoints,
      1,
      100,
      'maxMoveBasisPoints',
    );
    if (config.historyLimit < 1) {
      throw RangeError.range(config.historyLimit, 1, null, 'historyLimit');
    }
  }

  final MarketFeedConfig config;
  final Random _random;
  Timer? _timer;

  void start({
    required Iterable<Stock> stocks,
    required int Function(String symbol) readPricePaise,
    required void Function(PriceTick tick) onTick,
  }) {
    _timer ??= Timer.periodic(config.interval, (timer) {
      for (final stock in stocks) {
        if (!timer.isActive) break;
        final current = readPricePaise(stock.symbol);
        onTick(PriceTick(
          symbol: stock.symbol,
          ltpPaise: _nextPricePaise(stock, current),
        ));
      }
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  int _nextPricePaise(Stock stock, int current) {
    const basisPointsPerUnit = 10000;
    const halfUnit = basisPointsPerUnit ~/ 2;
    final maxMove = max(
      1,
      (current * config.maxMoveBasisPoints + halfUnit) ~/ basisPointsPerUnit,
    );
    final move = _random.nextInt(2 * maxMove + 1) - maxMove;

    // Keep the simulated session within 20% of its reference.
    final reference = stock.referencePaise;
    final lower = max(1, (reference * 4 + 4) ~/ 5);
    final upper = reference * 6 ~/ 5;
    return (current + move).clamp(lower, upper);
  }
}
