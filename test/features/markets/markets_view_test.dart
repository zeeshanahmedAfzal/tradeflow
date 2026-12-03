import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trading_app/core/constants/app_colors.dart';
import 'package:trading_app/core/market/controllers/market_controller.dart';
import 'package:trading_app/core/market/models/price_tick.dart';
import 'package:trading_app/core/trading/trading_store.dart';
import 'package:trading_app/features/markets/views/markets_view.dart';
import 'package:trading_app/features/markets/widgets/stock_row.dart';
import 'package:trading_app/features/trade/controllers/trade_controller.dart';
import 'package:trading_app/features/trade/views/trade_view.dart';
import 'package:trading_app/features/trade/widgets/trade_quote.dart';
import 'package:trading_app/features/watchlist/data/watchlist_store.dart';
import 'package:trading_app/main.dart' as app;

import '../watchlist/support/memory_watchlist_store.dart';
import '../../support/memory_trading_store.dart';

void main() {
  final search = find.byType(TextField);

  Future<MarketController> launch(
    WidgetTester tester,
    Size size, {
    bool keepFeedRunning = false,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Get.put<WatchlistStore>(MemoryWatchlistStore());
    addTearDown(() => Get.delete<WatchlistStore>());
    Get.put<TradingStore>(MemoryTradingStore());
    addTearDown(() => Get.delete<TradingStore>());
    app.main();
    await tester.pump();
    await tester.pump();
    final market = Get.find<MarketController>();
    addTearDown(market.stop);
    if (!keepFeedRunning) market.stop();
    return market;
  }

  testWidgets('lists the universe and opens the correct ticket for each stock',
      (tester) async {
    final market = await launch(tester, const Size(390, 1200));
    for (final stock in market.stocks) {
      expect(find.byKey(ValueKey(stock.symbol)), findsOneWidget);
    }
    expect(
        find.descendant(
            of: find.byType(StockRow),
            matching: find.byWidgetPredicate(
                (widget) => widget is CustomPaint && widget.painter != null)),
        findsNothing);
    await tester.tap(find.byKey(const ValueKey('RELIANCE')));
    await tester.pumpAndSettle();
    expect(find.byType(TradeView), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);
    final reliance = Get.find<TradeController>();
    expect(reliance.quote, same(market.requireQuote('RELIANCE')));
    expect(find.text('₹2,947.23'), findsWidgets);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(reliance.isClosed, isTrue);
    await tester.tap(find.byKey(const ValueKey('TCS')));
    await tester.pumpAndSettle();
    expect(find.text('TCS'), findsOneWidget);
    expect(tester.widget<TradeQuote>(find.byType(TradeQuote)).quote,
        same(market.requireQuote('TCS')));
    expect(find.text('₹4,113.60'), findsWidgets);
    expect(find.text('₹2,947.23'), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('search matches symbol and company, and clearing restores all',
      (tester) async {
    await launch(tester, const Size(390, 1200));
    await tester.enterText(search, ' reLia ');
    await tester.pumpAndSettle();
    expect(find.byType(StockRow), findsOneWidget);
    expect(find.byKey(const ValueKey('RELIANCE')), findsOneWidget);

    await tester.enterText(search, 'state bank');
    await tester.pumpAndSettle();
    expect(find.byType(StockRow), findsOneWidget);
    expect(find.byKey(const ValueKey('SBIN')), findsOneWidget);
    Get.find<MarketController>()
        .applyTick(const PriceTick(symbol: 'SBIN', ltpPaise: 83011));
    await tester.pumpAndSettle();
    expect(find.text('₹830.11'), findsOneWidget);

    await tester.enterText(search, 'no such company');
    await tester.pumpAndSettle();
    expect(find.text('No matching stocks'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.byType(StockRow), findsNWidgets(10));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a quote tick updates only its own row', (tester) async {
    final market = await launch(tester, const Size(390, 900));
    final reliance = find.byKey(const ValueKey('RELIANCE'));
    final tcs = find.byKey(const ValueKey('TCS'));
    final tcsPrice = find.descendant(of: tcs, matching: find.text('₹4,113.60'));
    final unchanged = tester.widget<Text>(tcsPrice);
    final view = tester.widget<MarketsView>(find.byType(MarketsView));
    market.applyTick(const PriceTick(symbol: 'RELIANCE', ltpPaise: 300123));
    await tester.pumpAndSettle();

    expect(find.descendant(of: reliance, matching: find.text('₹3,001.23')),
        findsOneWidget);
    expect(
        find.descendant(of: reliance, matching: find.text('+₹54.00 (+1.83%)')),
        findsOneWidget);
    expect(tester.widget<Text>(tcsPrice), same(unchanged));
    expect(tester.widget<MarketsView>(find.byType(MarketsView)), same(view));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('only the price changes color with tick direction',
      (tester) async {
    final market = await launch(tester, const Size(390, 900));
    final reliance = find.byKey(const ValueKey('RELIANCE'));
    Finder tint(Color color) => find.descendant(
          of: reliance,
          matching: find.byWidgetPredicate(
            (widget) => widget is ColoredBox && widget.color == color,
          ),
        );
    const up = PriceTick(symbol: 'RELIANCE', ltpPaise: 300000);
    const down = PriceTick(symbol: 'RELIANCE', ltpPaise: 299900);
    Color? priceColor(String amount) {
      final price = find.descendant(of: reliance, matching: find.text(amount));
      final text = tester.widget<Text>(price);
      return text.style?.color ??
          DefaultTextStyle.of(tester.element(price)).style.color;
    }

    final green = tint(AppColors.profit.withValues(alpha: .14));
    final red = tint(AppColors.loss.withValues(alpha: .14));

    market.applyTick(up);
    await tester.pump();
    expect(green, findsNothing);
    expect(priceColor('₹3,000.00'), AppColors.profit);
    market.applyTick(down);
    await tester.pump();
    expect(red, findsNothing);
    expect(priceColor('₹2,999.00'), AppColors.loss);
    await tester.pumpAndSettle();
    market.applyTick(down);
    await tester.pump();
    expect(green, findsNothing);
    expect(red, findsNothing);
    expect(priceColor('₹2,999.00'), AppColors.primaryText);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('mobile layout survives repeated feed updates and scrolling',
      (tester) async {
    final market = await launch(
      tester,
      const Size(320, 640),
      keepFeedRunning: true,
    );
    final quote = market.requireQuote('RELIANCE');
    final before = quote.price.historyPaise.length;
    for (var step = 0; step < 10; step++) {
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    }
    const stress = bool.fromEnvironment('TRADEFLOW_MARKET_STRESS');
    expect(quote.price.historyPaise.length - before, stress ? 10 : 2);
    final scrollable = find.byType(Scrollable).first;
    final lastStock = find.byKey(const ValueKey('AXISBANK'));
    await tester.scrollUntilVisible(lastStock, 180, scrollable: scrollable);
    await tester.pump();
    expect(lastStock, findsOneWidget);
    expect(
      tester
          .getRect(find.byType(CustomScrollView))
          .contains(tester.getCenter(lastStock)),
      isTrue,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
