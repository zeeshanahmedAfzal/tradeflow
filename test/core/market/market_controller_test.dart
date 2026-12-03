import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trading_app/core/market/controllers/market_controller.dart';
import 'package:trading_app/core/market/models/price_tick.dart';
import 'package:trading_app/core/market/services/mock_market_feed.dart';

void main() {
  late MarketController market;

  setUp(() {
    market = MarketController(feed: MockMarketFeed(random: Random(42)));
  });
  tearDown(() => market.stop());

  test('contains exactly the ten required stocks with positive INR prices', () {
    expect(
      market.stocks.map((stock) => stock.symbol),
      orderedEquals([
        'RELIANCE',
        'TCS',
        'INFY',
        'HDFCBANK',
        'ICICIBANK',
        'SBIN',
        'ITC',
        'LT',
        'BHARTIARTL',
        'AXISBANK',
      ]),
    );
    for (final stock in market.stocks) {
      final price = market.requireQuote(stock.symbol).price;
      expect(stock.referencePaise, greaterThan(0));
      expect(price.ltpPaise, stock.referencePaise);
      expect(price.previousPaise, price.ltpPaise);
    }
  });

  test('one tick replaces only the targeted symbol price', () {
    final before = {
      for (final stock in market.stocks)
        stock.symbol: market.requireQuote(stock.symbol).price,
    };
    final reliance = market.requireQuote('RELIANCE');
    market.applyTick(PriceTick(
      symbol: 'RELIANCE',
      ltpPaise: reliance.price.ltpPaise + 100,
    ));
    expect(reliance.price.ltpPaise, before['RELIANCE']!.ltpPaise + 100);
    for (final entry
        in before.entries.where((entry) => entry.key != 'RELIANCE')) {
      expect(market.requireQuote(entry.key).price, same(entry.value));
    }
  });

  test('retains the last tick and computes signed changes from the reference',
      () {
    final quote = market.requireQuote('RELIANCE');
    final reference = quote.stock.referencePaise;
    market.applyTick(PriceTick(symbol: 'RELIANCE', ltpPaise: reference + 123));
    market.applyTick(PriceTick(symbol: 'RELIANCE', ltpPaise: reference - 321));

    expect(quote.price.previousPaise, reference + 123);
    expect(quote.price.ltpPaise, reference - 321);
    expect(quote.price.changePaise, -321);
    expect(quote.price.changePercent, closeTo(-321 / reference * 100, 1e-12));
  });

  test('rejects nonpositive ticks and unknown symbols', () {
    final quote = market.requireQuote('ITC');
    final initial = quote.price;
    for (final invalid in [0, -100]) {
      expect(
        () => market.applyTick(PriceTick(symbol: 'ITC', ltpPaise: invalid)),
        throwsArgumentError,
      );
    }
    expect(
      () => market.applyTick(const PriceTick(symbol: 'UNKNOWN', ltpPaise: 100)),
      throwsArgumentError,
    );
    expect(quote.price, same(initial));
  });

  test('keeps the latest history samples in order', () {
    final configured = MarketController(
      feed: MockMarketFeed(config: const MarketFeedConfig(historyLimit: 3)),
    );
    final quote = configured.requireQuote('LT');
    final reference = quote.stock.referencePaise;
    for (var offset = 1; offset <= 6; offset++) {
      configured
          .applyTick(PriceTick(symbol: 'LT', ltpPaise: reference + offset));
    }
    expect(quote.price.historyPaise,
        [reference + 4, reference + 5, reference + 6]);
    expect(() => quote.price.historyPaise.clear(), throwsUnsupportedError);
  });

  test('independent feature lookups share one live quote by symbol', () {
    final marketsQuote = market.requireQuote('SBIN');
    final ticketQuote = market.requireQuote('SBIN');
    market.applyTick(
        PriceTick(symbol: 'SBIN', ltpPaise: marketsQuote.price.ltpPaise + 50));
    expect(ticketQuote, same(marketsQuote));
    expect(ticketQuote.price, same(marketsQuote.price));
  });

  testWidgets('only observers of the updated symbol rebuild', (tester) async {
    final builds = <String, int>{};
    Widget observe(String symbol) {
      final quote = market.requireQuote(symbol);
      return Obx(() {
        builds.update(symbol, (count) => count + 1, ifAbsent: () => 1);
        return Text('${quote.price.ltpPaise}');
      });
    }

    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: Column(children: [observe('RELIANCE'), observe('TCS')]),
    ));
    final initial = market.requireQuote('RELIANCE').price.ltpPaise;
    market.applyTick(PriceTick(symbol: 'RELIANCE', ltpPaise: initial + 1));
    await tester.pumpAndSettle();

    expect(builds, {'RELIANCE': 2, 'TCS': 1});
  });

  testWidgets('normal cadence supports idempotent start, stop and restart',
      (tester) async {
    final quote = market.requireQuote('TCS');
    market.start();
    market.start();
    await tester.pump(const Duration(seconds: 1));
    expect(quote.price.historyPaise, hasLength(2));

    market.stop();
    market.stop();
    final stopped = quote.price;
    await tester.pump(const Duration(seconds: 3));
    expect(quote.price, same(stopped));

    market.start();
    await tester.pump(const Duration(seconds: 1));
    expect(quote.price.historyPaise, hasLength(3));
    market.stop();
  });

  testWidgets('stress mode emits fifty bounded ticks each second',
      (tester) async {
    final stressed = MarketController(
        feed: MockMarketFeed(
      config: MarketFeedConfig.stress,
      random: Random(42),
    ));
    stressed.start();
    try {
      await tester.pump(const Duration(seconds: 1));
      final walks = <String>{};
      for (final stock in stressed.stocks) {
        final history = stressed.requireQuote(stock.symbol).price.historyPaise;
        expect(history, hasLength(6));
        final moves = <int>[];
        for (var index = 1; index < history.length; index++) {
          final previous = history[index - 1];
          final move = history[index] - previous;
          expect(move.abs(), lessThanOrEqualTo((previous * 8 / 10000).round()));
          moves.add(move);
        }
        walks.add(moves.join(','));
      }
      expect(walks, hasLength(10));

      await tester.pump(const Duration(minutes: 5));
      for (final stock in stressed.stocks) {
        final history = stressed.requireQuote(stock.symbol).price.historyPaise;
        expect(history, hasLength(60));
        for (final sample in history) {
          expect(sample, greaterThan(0));
          expect(
              sample,
              inInclusiveRange(
                (stock.referencePaise * 0.8).ceil(),
                (stock.referencePaise * 1.2).floor(),
              ));
        }
      }
    } finally {
      stressed.stop();
    }
  });
}
