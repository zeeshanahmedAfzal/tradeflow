import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trading_app/core/constants/app_colors.dart';
import 'package:trading_app/core/market/controllers/market_controller.dart';
import 'package:trading_app/core/market/models/price_tick.dart';
import 'package:trading_app/core/trading/order_side.dart';
import 'package:trading_app/core/trading/trading_repository.dart';
import 'package:trading_app/core/trading/trading_store.dart';
import 'package:trading_app/core/widgets/app_surface.dart';
import 'package:trading_app/features/portfolio/controllers/portfolio_controller.dart';
import 'package:trading_app/features/portfolio/models/holding.dart';
import 'package:trading_app/features/portfolio/models/portfolio_valuation.dart';
import 'package:trading_app/features/portfolio/views/portfolio_view.dart';
import 'package:trading_app/features/portfolio/widgets/portfolio_overview.dart';
import 'package:trading_app/features/trade/controllers/trade_controller.dart';
import 'package:trading_app/features/trade/services/order_execution.dart';
import 'package:trading_app/features/trade/views/order_confirmation_view.dart';
import 'package:trading_app/features/watchlist/data/watchlist_store.dart';
import 'package:trading_app/main.dart' as app;

import '../../support/memory_trading_store.dart';
import '../watchlist/support/memory_watchlist_store.dart';

void main() {
  Future<MarketController> launch(
    WidgetTester tester, {
    Size size = const Size(390, 960),
    bool keepFeedRunning = false,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Get.put<WatchlistStore>(MemoryWatchlistStore());
    Get.put<TradingStore>(MemoryTradingStore());
    addTearDown(() => Get.delete<WatchlistStore>());
    addTearDown(() => Get.delete<TradingStore>());
    app.main();
    // Initialize without waiting for the live feed to become idle.
    await tester.pump();
    await tester.pump();
    final market = Get.find<MarketController>();
    addTearDown(market.stop);
    if (!keepFeedRunning) market.stop();
    return market;
  }

  final portfolio = find.byType(PortfolioView);
  final overview = find.byType(PortfolioOverview);
  final sort = find.byKey(const ValueKey('holdings-sort'));
  final list =
      find.descendant(of: portfolio, matching: find.byType(SliverList));
  Finder inOverview(String text) =>
      find.descendant(of: overview, matching: find.text(text));
  Finder row(String symbol) =>
      find.descendant(of: portfolio, matching: find.byKey(ValueKey(symbol)));
  Finder field(String symbol, String text) =>
      find.descendant(of: row(symbol), matching: find.text(text));

  Future<void> openPortfolio(WidgetTester tester) async {
    await tester.tap(find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Portfolio'),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
  }

  Future<void> selectSort(WidgetTester tester, String label) async {
    await tester.ensureVisible(sort);
    await tester.tap(sort);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, label));
    await tester.pumpAndSettle();
  }

  void tick(MarketController market, String symbol, int paise) =>
      market.applyTick(PriceTick(symbol: symbol, ltpPaise: paise));

  testWidgets('holdings header has compact spacing above and below',
      (tester) async {
    final market = await launch(tester);
    await OrderExecution(market, Get.find<TradingRepository>())
        .place(symbol: 'TCS', side: OrderSide.buy, input: '1');
    await openPortfolio(tester);

    final toolbar = find.ancestor(of: sort, matching: find.byType(AppSurface));
    final headerBounds = tester.getRect(toolbar);
    final allocation = tester.getRect(find.byType(PortfolioAllocation));
    expect(headerBounds.top - allocation.bottom, 4);
    expect(tester.getRect(row('TCS')).top - headerBounds.bottom, 8);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('sort options open below the selected sort control',
      (tester) async {
    final market = await launch(tester);
    final engine = OrderExecution(market, Get.find<TradingRepository>());
    await engine.place(symbol: 'TCS', side: OrderSide.buy, input: '1');
    Get.find<PortfolioController>().selectSort(PortfolioSort.symbol);
    await openPortfolio(tester);

    final toolbar = find.ancestor(of: sort, matching: find.byType(AppSurface));
    expect(toolbar, findsOneWidget);
    final background = tester.firstWidget<DecoratedBox>(
        find.descendant(of: toolbar, matching: find.byType(DecoratedBox)));
    expect((background.decoration as BoxDecoration).color, AppColors.surface);
    final title = tester.getCenter(find.text('Holdings'));
    final sortCenter = tester.getCenter(sort);
    expect(title.dy, sortCenter.dy);
    expect(title.dx, lessThan(sortCenter.dx));

    final bottom = tester.getBottomLeft(sort).dy;
    await tester.tap(sort);
    await tester.pumpAndSettle();
    final first = find.widgetWithText(MenuItemButton, 'P&L (₹)').hitTestable();
    expect(tester.getTopLeft(first).dy, greaterThan(bottom));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'empty portfolio shows zero totals and Browsing keeps feed active',
      (tester) async {
    final market = await launch(
      tester,
      size: const Size(320, 640),
      keepFeedRunning: true,
    );
    await openPortfolio(tester);
    expect(find.text('You don’t own any stocks yet'), findsOneWidget);
    expect(inOverview('₹0.00'), findsNWidgets(3));
    expect(inOverview('0.00%'), findsOneWidget);
    expect(find.byType(PortfolioAllocation), findsNothing);

    final quote = market.requireQuote('TCS');
    final before = quote.price.historyPaise.length;
    await tester.pump(const Duration(seconds: 1));
    const stress = bool.fromEnvironment('TRADEFLOW_MARKET_STRESS');
    expect(quote.price.historyPaise.length - before, stress ? 5 : 1);

    await tester.ensureVisible(find.text('Browse Markets'));
    await tester.pump();
    await tester.tap(find.text('Browse Markets'));
    await tester.pump();
    expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        0);
    expect(find.text('NSE Equities').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'summary and allocation are live and rankings reuse unaffected rows',
      (tester) async {
    final market = await launch(tester);
    final engine = OrderExecution(market, Get.find<TradingRepository>());
    tick(market, 'TCS', 300101);
    tick(market, 'INFY', 100200);
    await engine.place(symbol: 'TCS', side: OrderSide.buy, input: '1');
    await engine.place(symbol: 'INFY', side: OrderSide.buy, input: '2');
    tick(market, 'TCS', 305101);
    tick(market, 'INFY', 100100);
    await openPortfolio(tester);

    expect(inOverview('₹5,005.01'), findsOneWidget);
    expect(inOverview('₹5,053.01'), findsOneWidget);
    expect(inOverview('+₹48.00'), findsOneWidget);
    expect(inOverview('+0.96%'), findsOneWidget);
    expect(inOverview('Total Unrealized P&L'), findsOneWidget);
    expect(field('INFY', 'Invested amount'), findsOneWidget);
    expect(field('INFY', '₹2,004.00'), findsOneWidget);
    expect(field('TCS', '+₹50.00'), findsOneWidget);
    expect(field('INFY', '-₹2.00'), findsOneWidget);
    await tester.tap(find.byTooltip('Show allocation'));
    await tester.pumpAndSettle();
    expect(
        find.textContaining('TCS 60.38%', findRichText: true), findsOneWidget);
    expect(
        find.textContaining('INFY 39.62%', findRichText: true), findsOneWidget);
    expect(find.descendant(of: sort, matching: find.text('P&L (₹)')),
        findsOneWidget);
    expect(tester.getTopLeft(row('TCS')).dy,
        lessThan(tester.getTopLeft(row('INFY')).dy));

    final originalSliver = tester.widget<SliverList>(list);
    final infyPrice = tester.widget<Text>(field('INFY', '₹1,001.00'));
    tick(market, 'TCS', 306101);
    await tester.pumpAndSettle();
    expect(field('TCS', '+₹60.00'), findsOneWidget);
    expect(inOverview('+₹58.00'), findsOneWidget);
    expect(tester.widget<SliverList>(list), same(originalSliver));
    expect(tester.widget<Text>(field('INFY', '₹1,001.00')), same(infyPrice));

    tick(market, 'TCS', 295001);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(row('INFY')).dy,
        lessThan(tester.getTopLeft(row('TCS')).dy));
    expect(tester.widget<Text>(field('INFY', '₹1,001.00')), same(infyPrice));
    expect(field('TCS', '₹2,950.01'), findsNWidgets(2));

    await selectSort(tester, 'Current Value');
    expect(tester.getTopLeft(row('TCS')).dy,
        lessThan(tester.getTopLeft(row('INFY')).dy));
    tick(market, 'INFY', 160000);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(row('INFY')).dy,
        lessThan(tester.getTopLeft(row('TCS')).dy));

    await selectSort(tester, 'Symbol');
    expect(tester.getTopLeft(row('INFY')).dy,
        lessThan(tester.getTopLeft(row('TCS')).dy));
    await tester.tap(find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Orders'),
    ));
    await tester.pumpAndSettle();
    await openPortfolio(tester);
    expect(find.descendant(of: sort, matching: find.text('Symbol')),
        findsOneWidget);
    tick(market, 'INFY', 100100);
    tick(market, 'TCS', 299901);
    await tester.pumpAndSettle();
    await selectSort(tester, 'P&L (₹)');
    expect(field('TCS', '-₹2.00'), findsOneWidget);
    expect(field('INFY', '-₹2.00'), findsOneWidget);
    expect(tester.getTopLeft(row('INFY')).dy,
        lessThan(tester.getTopLeft(row('TCS')).dy));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('populated portfolio stays in sync with the running feed',
      (tester) async {
    final market = await launch(
      tester,
      size: const Size(320, 720),
      keepFeedRunning: true,
    );
    final engine = OrderExecution(market, Get.find<TradingRepository>());
    await engine.place(symbol: 'TCS', side: OrderSide.buy, input: '1');
    await engine.place(symbol: 'INFY', side: OrderSide.buy, input: '2');
    await openPortfolio(tester);

    final tcs = market.requireQuote('TCS');
    final infy = market.requireQuote('INFY');
    final before = tcs.price.historyPaise.length;
    for (var step = 0; step < 10; step++) {
      await tester.pump(const Duration(milliseconds: 200));
      final expected =
          BigInt.from(tcs.price.ltpPaise + 2 * infy.price.ltpPaise);
      expect(tester.widget<PortfolioOverview>(overview).value.marketPaise,
          expected);
      expect(tester.takeException(), isNull);
    }
    const stress = bool.fromEnvironment('TRADEFLOW_MARKET_STRESS');
    expect(tcs.price.historyPaise.length - before, stress ? 10 : 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'buys update weighted cost and selling from a holding updates the dashboard',
      (tester) async {
    final market = await launch(tester);
    final repository = Get.find<TradingRepository>();
    final engine = OrderExecution(market, repository);
    await openPortfolio(tester);
    tick(market, 'TCS', 200001);
    await engine.place(symbol: 'TCS', side: OrderSide.buy, input: '2');
    await tester.pumpAndSettle();
    expect(field('TCS', 'Qty 2'), findsOneWidget);

    tick(market, 'TCS', 230004);
    await engine.place(symbol: 'TCS', side: OrderSide.buy, input: '1');
    await tester.pumpAndSettle();
    expect(field('TCS', 'Qty 3'), findsOneWidget);
    expect(field('TCS', '₹2,100.02'), findsOneWidget);
    expect(field('TCS', '₹6,300.06'), findsOneWidget);
    await tester.tap(find.byTooltip('Show allocation'));
    await tester.pumpAndSettle();
    expect(
        find.textContaining('TCS 100.00%', findRichText: true), findsOneWidget);
    await selectSort(tester, 'Symbol');

    Future<void> sell(int shares, int available) async {
      await tester.ensureVisible(row('TCS'));
      await tester.tap(field('TCS', 'TCS'));
      await tester.pumpAndSettle();
      final ticket = Get.find<TradeController>();
      expect(ticket.quote, same(market.requireQuote('TCS')));
      await tester.tap(find.text('SELL'));
      await tester.pumpAndSettle();
      expect(ticket.estimate!.availableShares, available);
      expect(
          ticket.estimate!.availableShares, repository.availableShares('TCS'));
      if (shares == 2) {
        await tester.tap(find.byTooltip('Increase quantity'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.widgetWithText(FilledButton, 'Place Sell Order'));
      await tester.pumpAndSettle();
      expect(find.byType(OrderConfirmationView), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }

    await sell(1, 3);
    expect(find.descendant(of: sort, matching: find.text('Symbol')),
        findsOneWidget);
    expect(field('TCS', 'Qty 2'), findsOneWidget);
    expect(field('TCS', '₹2,100.02'), findsOneWidget);
    expect(field('TCS', '₹4,200.04'), findsOneWidget);
    await sell(2, 2);
    expect(row('TCS'), findsNothing);
    expect(inOverview('₹0.00'), findsNWidgets(3));
    expect(repository.account!.holdings, isEmpty);
    expect(find.text('You don’t own any stocks yet'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('allocation expands to show the chart and collapses again',
      (tester) async {
    const tcs = Holding(
        symbol: 'TCS', quantity: 1, averagePaise: 100, investedPaise: 100);
    const infy = Holding(
        symbol: 'INFY', quantity: 1, averagePaise: 100, investedPaise: 100);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PortfolioAllocation(
          value: PortfolioValuation([
            HoldingValuation(tcs, 100),
            HoldingValuation(infy, 200),
          ]),
        ),
      ),
    ));
    final segments = find.descendant(
      of: find.byType(PortfolioAllocation),
      matching: find.byType(ColoredBox),
    );
    expect(segments, findsNothing);
    final card = find.byType(PortfolioAllocation);
    final title = find.text('Allocation');
    final expand = find.byTooltip('Show allocation');
    expect(tester.getSize(card).height, 48);
    expect(expand, findsOneWidget);
    expect(tester.getCenter(title).dy, tester.getCenter(expand).dy);
    expect(
        tester.getRect(expand).left, greaterThan(tester.getRect(title).left));
    expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);
    await tester.tap(expand);
    await tester.pumpAndSettle();
    expect(segments, findsNWidgets(2));
    for (var index = 0; index < 2; index++) {
      expect(tester.getSize(segments.at(index)).height, 8);
      expect(tester.getSize(segments.at(index)).width, greaterThan(0));
    }
    expect(
        find.textContaining('TCS 33.33%', findRichText: true), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_up), findsOneWidget);
    await tester.tap(find.byTooltip('Hide allocation'));
    await tester.pumpAndSettle();
    expect(tester.getSize(card).height, 48);
    expect(segments, findsNothing);
    expect(find.textContaining('TCS 33.33%', findRichText: true), findsNothing);
  });

  testWidgets('allocation displays a zero market value without drawing a bar',
      (tester) async {
    const holding = Holding(
        symbol: 'TCS', quantity: 1, averagePaise: 100, investedPaise: 100);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PortfolioAllocation(
            value: PortfolioValuation([HoldingValuation(holding, 0)])),
      ),
    ));
    await tester.tap(find.byTooltip('Show allocation'));
    await tester.pumpAndSettle();
    expect(find.text('No priced allocation yet.'), findsOneWidget);
    expect(
        find.textContaining('TCS 0.00%', findRichText: true), findsOneWidget);
    expect(find.byType(ClipRRect), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
