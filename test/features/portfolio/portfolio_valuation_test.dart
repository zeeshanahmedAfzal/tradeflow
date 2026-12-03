import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/market/market_price_format.dart';
import 'package:trading_app/features/portfolio/models/holding.dart';
import 'package:trading_app/features/portfolio/models/portfolio_valuation.dart';

void main() {
  const a = Holding(
      symbol: 'TCS', quantity: 3, averagePaise: 101, investedPaise: 302);
  const b = Holding(
      symbol: 'INFY', quantity: 2, averagePaise: 202, investedPaise: 404);

  test('positions use persisted cost basis and exact integer-paise LTP', () {
    final gain = HoldingValuation(a, 116);
    final loss = HoldingValuation(b, 192);
    expect(gain.investedPaise, BigInt.from(302));
    expect(gain.marketPaise, BigInt.from(348));
    expect(gain.pnlPaise, BigInt.from(46));
    expect(gain.pnlBasisPoints, BigInt.from(1523));
    expect(loss.pnlPaise, BigInt.from(-20));
    expect(loss.pnlBasisPoints, BigInt.from(-495));

    final total = PortfolioValuation([gain, loss]);
    expect(total.investedPaise, BigInt.from(706));
    expect(total.marketPaise, BigInt.from(732));
    expect(total.pnlPaise, BigInt.from(26));
    expect(total.pnlBasisPoints, BigInt.from(368));
    expect(total.allocationOf(gain), BigInt.from(4754));
    expect(total.allocationOf(loss), BigInt.from(5246));
  });

  test('empty and zero value safely return zero percentages', () {
    final summary = PortfolioValuation([]);
    expect(summary.investedPaise, BigInt.zero);
    expect(summary.marketPaise, BigInt.zero);
    expect(summary.pnlPaise, BigInt.zero);
    expect(summary.pnlBasisPoints, BigInt.zero);
    final zero = HoldingValuation(
      const Holding(
          symbol: 'ZERO', quantity: 1, averagePaise: 0, investedPaise: 0),
      0,
    );
    expect(zero.pnlBasisPoints, BigInt.zero);
    expect(PortfolioValuation([zero]).allocationOf(zero), BigInt.zero);
  });

  test('half basis-point P&L rounds symmetrically for gains and losses', () {
    const holding = Holding(
      symbol: 'TCS',
      quantity: 1,
      averagePaise: 20000,
      investedPaise: 20000,
    );
    final gain = HoldingValuation(holding, 20001);
    final loss = HoldingValuation(holding, 19999);
    expect(gain.pnlBasisPoints, BigInt.one);
    expect(loss.pnlBasisPoints, -BigInt.one);
    expect(PortfolioValuation([loss]).pnlBasisPoints, -BigInt.one);
  });

  test(
      'missing quotes keep invested cost but mark current totals as incomplete',
      () {
    final unknown = HoldingValuation(b, null);
    final known = HoldingValuation(a, 116);
    final summary = PortfolioValuation([known, unknown]);
    expect(summary.investedPaise, BigInt.from(706));
    expect(summary.hasUnpricedHoldings, isTrue);
    expect(summary.marketPaise, isNull);
    expect(summary.pnlPaise, isNull);
    expect(unknown.pnlBasisPoints, isNull);
    expect(summary.allocationOf(known), BigInt.from(10000));
    expect(summary.allocationOf(unknown), BigInt.zero);
  });

  test('allocation shares sum to 100% and tied remainders use symbol order',
      () {
    HoldingValuation position(String symbol) => HoldingValuation(
          Holding(
              symbol: symbol, quantity: 1, averagePaise: 1, investedPaise: 1),
          1,
        );
    final tcs = position('TCS');
    final infy = position('INFY');
    final lt = position('LT');
    final value = PortfolioValuation([lt, tcs, infy]);
    expect(value.allocationOf(infy), BigInt.from(3334));
    expect(value.allocationOf(lt), BigInt.from(3333));
    expect(value.allocationOf(tcs), BigInt.from(3333));
  });

  test('large valuation products and INR formatting preserve every paise', () {
    const large = Holding(
      symbol: 'TCS',
      quantity: 1000000,
      averagePaise: 9007199255,
      investedPaise: 9007199254740991,
    );
    final result = HoldingValuation(large, 9007199254740990);
    expect(result.marketPaise, BigInt.parse('9007199254740990000000'));
    expect(result.pnlPaise, BigInt.parse('9007190247541735259009'));
    expect(MarketPriceFormat.exactInr(BigInt.parse('-9007199254740991000001')),
        '-₹9,00,71,99,25,47,40,99,10,000.01');
  });
}
