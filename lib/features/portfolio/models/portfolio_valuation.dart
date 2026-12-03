import 'holding.dart';

class HoldingValuation {
  HoldingValuation(this.holding, this.ltpPaise)
      : investedPaise = BigInt.from(holding.investedPaise),
        quoteValuePaise = ltpPaise == null
            ? null
            : BigInt.from(holding.quantity) * BigInt.from(ltpPaise);

  final Holding holding;
  final int? ltpPaise;
  final BigInt investedPaise;
  final BigInt? quoteValuePaise;

  // The value of a short is its held proceeds and margin less the buyback cost.
  BigInt? get marketPaise {
    final quoteValue = quoteValuePaise;
    if (quoteValue == null) return null;
    return holding.isShort ? (investedPaise << 1) - quoteValue : quoteValue;
  }

  BigInt? get pnlPaise =>
      marketPaise == null ? null : marketPaise! - investedPaise;
  BigInt? get pnlBasisPoints {
    final pnl = pnlPaise;
    return pnl == null ? null : _basisPoints(pnl, investedPaise);
  }
}

class PortfolioValuation {
  PortfolioValuation._(
    this.positions,
    this.investedPaise,
    this.pricedMarketPaise,
    this.hasUnpricedHoldings,
  );

  factory PortfolioValuation(Iterable<HoldingValuation> positions) {
    final entries = List<HoldingValuation>.unmodifiable(positions);
    var invested = BigInt.zero;
    var market = BigInt.zero;
    var incomplete = false;
    for (final entry in entries) {
      invested += entry.investedPaise;
      final value = entry.marketPaise;
      if (value == null) {
        incomplete = true;
      } else {
        market += value;
      }
    }
    return PortfolioValuation._(entries, invested, market, incomplete);
  }

  final List<HoldingValuation> positions;
  final BigInt investedPaise;
  final BigInt pricedMarketPaise;
  final bool hasUnpricedHoldings;

  BigInt? get marketPaise => hasUnpricedHoldings ? null : pricedMarketPaise;
  BigInt? get pnlPaise =>
      hasUnpricedHoldings ? null : pricedMarketPaise - investedPaise;
  BigInt? get pnlBasisPoints {
    final pnl = pnlPaise;
    return pnl == null ? null : _basisPoints(pnl, investedPaise);
  }

  late final _allocations = _allocateBasisPoints();
  late final allocationValuePaise =
      positions.fold(BigInt.zero, (total, position) {
    final value = position.marketPaise;
    return value != null && value > BigInt.zero ? total + value : total;
  });

  BigInt allocationOf(HoldingValuation position) =>
      _allocations[position.holding.symbol] ?? BigInt.zero;

  Map<String, BigInt> _allocateBasisPoints() {
    if (allocationValuePaise == BigInt.zero) return const {};
    final allocations = <String, BigInt>{};
    final remainders = <({String symbol, BigInt amount})>[];
    var remaining = _basisPointsPerUnit;
    for (final position in positions) {
      final market = position.marketPaise;
      if (market == null || market <= BigInt.zero) continue;
      final symbol = position.holding.symbol;
      final scaled = market * _basisPointsPerUnit;
      final share = scaled ~/ allocationValuePaise;
      allocations[symbol] = share;
      remaining -= share;
      remainders.add((symbol: symbol, amount: scaled % allocationValuePaise));
    }

    // Assign leftover basis points to the largest fractional shares first.
    remainders.sort((first, second) {
      final byRemainder = second.amount.compareTo(first.amount);
      return byRemainder == 0
          ? first.symbol.compareTo(second.symbol)
          : byRemainder;
    });
    for (final entry in remainders.take(remaining.toInt())) {
      allocations[entry.symbol] = allocations[entry.symbol]! + BigInt.one;
    }
    return allocations;
  }
}

final _basisPointsPerUnit = BigInt.from(10000);
final _two = BigInt.from(2);

BigInt _basisPoints(BigInt numerator, BigInt denominator) {
  if (denominator == BigInt.zero) return BigInt.zero;
  final rounded =
      (numerator.abs() * _basisPointsPerUnit + denominator ~/ _two) ~/
          denominator;
  return numerator.isNegative ? -rounded : rounded;
}
