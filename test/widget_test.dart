import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trading_app/app/bindings/market_binding.dart';
import 'package:trading_app/app/routes/trade_route.dart';
import 'package:trading_app/core/market/controllers/market_controller.dart';
import 'package:trading_app/core/market/models/price_tick.dart';
import 'package:trading_app/core/trading/order_side.dart';
import 'package:trading_app/core/trading/trading_repository.dart';
import 'package:trading_app/core/trading/trading_store.dart';
import 'package:trading_app/features/trade/services/order_execution.dart';
import 'package:trading_app/features/watchlist/data/watchlist_store.dart';
import 'package:trading_app/main.dart' as app;

import 'features/watchlist/support/memory_watchlist_store.dart';
import 'support/memory_trading_store.dart';

void main() {
  testWidgets('live portfolio P&L stays visible across screens',
      (tester) async {
    Get.put<WatchlistStore>(MemoryWatchlistStore());
    addTearDown(() => Get.delete<WatchlistStore>());
    Get.put<TradingStore>(MemoryTradingStore());
    addTearDown(() => Get.delete<TradingStore>());
    app.main();
    await tester.pump();
    await tester.pump();

    final market = Get.find<MarketController>()..stop();
    final execution = OrderExecution(market, Get.find<TradingRepository>());
    Finder indicator(String amount) =>
        find.byTooltip('Live unrealized portfolio P&L: $amount').hitTestable();
    void tick(int price) =>
        market.applyTick(PriceTick(symbol: 'TCS', ltpPaise: price));

    expect(indicator('₹0.00'), findsOneWidget);
    tick(10000);
    await execution.place(symbol: 'TCS', side: OrderSide.buy, input: '1');
    tick(11050);
    await tester.pumpAndSettle();
    for (final tab in ['Watchlist', 'Portfolio', 'Orders', 'Markets']) {
      await tester.tap(find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(tab),
      ));
      await tester.pumpAndSettle();
      expect(indicator('+₹10.50'), findsOneWidget);
    }

    TradeRoute.open('TCS');
    await tester.pumpAndSettle();
    tick(9500);
    await tester.pumpAndSettle();
    expect(indicator('-₹5.00'), findsOneWidget);

    final submit = find.widgetWithText(FilledButton, 'Place Buy Order');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Order executed'), findsOneWidget);
    tick(9600);
    await tester.pumpAndSettle();
    expect(indicator('-₹3.00'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('TradeFlow launches on Markets and opens each tab',
      (tester) async {
    Get.put<WatchlistStore>(MemoryWatchlistStore());
    addTearDown(() => Get.delete<WatchlistStore>());
    Get.put<TradingStore>(MemoryTradingStore());
    addTearDown(() => Get.delete<TradingStore>());
    app.main();
    await tester.pump();
    await tester.pump();

    final market = Get.find<MarketController>();
    final quote = market.requireQuote('RELIANCE');
    final duplicateBinding = MarketBinding()..dependencies();
    duplicateBinding.dispose();
    expect(Get.find<MarketController>(), same(market));

    final navigation = find.byType(NavigationBar);
    expect(navigation, findsOneWidget);
    expect(tester.widget<NavigationBar>(navigation).selectedIndex, 0);
    expect(find.text('TradeFlow'), findsOneWidget);

    const tabs = ['Markets', 'Watchlist', 'Portfolio', 'Orders'];
    const sections = [
      'NSE Equities',
      'Your watchlist is empty',
      'Holdings',
      'No orders yet'
    ];
    expect(find.text(sections.first), findsOneWidget);
    for (final index in [1, 2, 3, 0]) {
      await tester.tap(
        find.descendant(of: navigation, matching: find.text(tabs[index])),
      );
      // Advance tab transitions without waiting for the live feed to go idle.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(
          Get.find<MarketController>().requireQuote('RELIANCE'), same(quote));
      if (index == 1) {
        const stress = bool.fromEnvironment('TRADEFLOW_MARKET_STRESS');
        final before = quote.price.historyPaise.length;
        await tester.pump(const Duration(seconds: 1));
        expect(quote.price.historyPaise, hasLength(before + (stress ? 5 : 1)));
      }
      expect(tester.widget<NavigationBar>(navigation).selectedIndex, index);
      for (final section in sections) {
        expect(
          find.text(section).hitTestable(),
          section == sections[index] ? findsOneWidget : findsNothing,
        );
      }
    }

    await tester.pumpWidget(const SizedBox.shrink());
    expect(Get.isRegistered<MarketController>(), isFalse);
    expect(market.isClosed, isTrue);
    final stopped = quote.price;
    await tester.pump(const Duration(seconds: 1));
    expect(quote.price, same(stopped));
    expect(tester.takeException(), isNull);
  });
}
