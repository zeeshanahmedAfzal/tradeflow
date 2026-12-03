import 'package:get/get.dart';

import '../models/price_tick.dart';
import '../models/stock.dart';
import '../models/stock_price.dart';
import '../models/stock_universe.dart';
import '../services/mock_market_feed.dart';

class MarketController extends GetxController {
  MarketController({required MockMarketFeed feed}) : _feed = feed;

  final MockMarketFeed _feed;
  final _quotes = {
    for (final stock in stockUniverse) stock.symbol: StockQuote._(stock),
  };

  List<Stock> get stocks => stockUniverse;

  StockQuote? quoteFor(String symbol) => _quotes[symbol];

  StockQuote requireQuote(String symbol) {
    return quoteFor(symbol) ??
        (throw ArgumentError.value(symbol, 'symbol', 'Unknown stock'));
  }

  @override
  void onInit() {
    super.onInit();
    start();
  }

  void start() {
    if (isClosed) return;
    _feed.start(
      stocks: stocks,
      readPricePaise: (symbol) => requireQuote(symbol).price.ltpPaise,
      onTick: applyTick,
    );
  }

  void stop() => _feed.stop();

  void applyTick(PriceTick tick) {
    if (isClosed) return;
    if (tick.ltpPaise <= 0) {
      throw ArgumentError.value(tick.ltpPaise, 'ltpPaise', 'Must be positive');
    }
    requireQuote(tick.symbol)._apply(tick, _feed.config.historyLimit);
  }

  @override
  void onClose() {
    stop();
    for (final quote in _quotes.values) {
      quote._price.close();
    }
    super.onClose();
  }
}

/// Stable, read-only handle for a stock and its independently reactive price.
class StockQuote {
  StockQuote._(this.stock)
      : _price = StockPrice(
          referencePaise: stock.referencePaise,
          ltpPaise: stock.referencePaise,
          previousPaise: stock.referencePaise,
          historyPaise: [stock.referencePaise],
        ).obs;

  final Stock stock;
  final Rx<StockPrice> _price;

  /// Read inside an Obx to track changes for just this symbol.
  StockPrice get price => _price.value;

  void _apply(PriceTick tick, int historyLimit) {
    final before = price;
    final history = before.historyPaise;
    final start = history.length == historyLimit ? 1 : 0;
    _price.value = StockPrice(
      referencePaise: stock.referencePaise,
      ltpPaise: tick.ltpPaise,
      previousPaise: before.ltpPaise,
      historyPaise: [...history.skip(start), tick.ltpPaise],
    );
  }
}
