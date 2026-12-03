import 'package:get/get.dart';

import '../../../core/market/controllers/market_controller.dart';
import '../../../core/trading/trading_repository.dart';
import '../models/holding.dart';
import '../models/portfolio_valuation.dart';

enum PortfolioSort { pnl, value, symbol }

class PortfolioPosition {
  const PortfolioPosition(this.holding, this.quote);

  final Holding holding;
  final StockQuote? quote;
  String get symbol => holding.symbol;

  HoldingValuation get valuation =>
      HoldingValuation(holding, quote?.price.ltpPaise);
}

class PortfolioController extends GetxController {
  PortfolioController(this._repository, this._market);

  final TradingRepository _repository;
  final MarketController _market;
  final _sort = PortfolioSort.pnl.obs;

  PortfolioSort get sort => _sort.value;
  String? get loadError => _repository.loadError;
  void selectSort(PortfolioSort sort) => _sort.value = sort;

  List<PortfolioPosition>? get positions {
    final holdings = _repository.account?.holdings;
    if (holdings == null) return null;
    final symbols = holdings.keys.toList()..sort();
    return [
      for (final symbol in symbols)
        PortfolioPosition(holdings[symbol]!, _market.quoteFor(symbol)),
    ];
  }

  PortfolioValuation valuation(Iterable<PortfolioPosition> positions) =>
      PortfolioValuation(positions.map((position) => position.valuation));

  List<PortfolioPosition> sortedPositions(List<PortfolioPosition> positions) {
    final mode = sort;
    if (mode == PortfolioSort.symbol || positions.length < 2) return positions;

    final ranked = positions.map((position) {
      final valuation = position.valuation;
      final rank = mode == PortfolioSort.pnl
          ? valuation.pnlPaise
          : valuation.marketPaise;
      return (position: position, rank: rank);
    }).toList()
      ..sort((first, second) {
        final a = first.rank;
        final b = second.rank;
        if (a == null && b != null) return 1;
        if (a != null && b == null) return -1;
        final rank = a != null && b != null ? b.compareTo(a) : 0;
        return rank == 0
            ? first.position.symbol.compareTo(second.position.symbol)
            : rank;
      });
    return [for (final entry in ranked) entry.position];
  }
}
