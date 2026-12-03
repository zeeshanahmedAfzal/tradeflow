import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trading_app/app/routes/trade_route.dart';
import 'package:trading_app/core/constants/app_colors.dart';
import 'package:trading_app/core/market/controllers/market_controller.dart';
import 'package:trading_app/core/market/models/price_tick.dart';
import 'package:trading_app/core/trading/trading_repository.dart';
import 'package:trading_app/core/trading/trading_store.dart';
import 'package:trading_app/features/trade/controllers/trade_controller.dart';
import 'package:trading_app/features/trade/models/trade_estimate.dart';
import 'package:trading_app/features/trade/views/order_confirmation_view.dart';
import 'package:trading_app/features/trade/widgets/order_summary.dart';
import 'package:trading_app/features/orders/views/orders_view.dart';
import 'package:trading_app/features/watchlist/data/watchlist_store.dart';
import 'package:trading_app/main.dart' as app;

import '../watchlist/support/memory_watchlist_store.dart';
import '../../support/memory_trading_store.dart';
import '../../support/legacy_short_account.dart';

void main() {
  Future<MarketController> launch(
    WidgetTester tester, {
    Size size = const Size(390, 940),
    MemoryTradingStore? store,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Get.put<WatchlistStore>(MemoryWatchlistStore());
    addTearDown(() => Get.delete<WatchlistStore>());
    Get.put<TradingStore>(store ?? MemoryTradingStore());
    addTearDown(() => Get.delete<TradingStore>());
    app.main();
    await tester.pump();
    await tester.pump();
    final market = Get.find<MarketController>();
    market.stop();
    return market;
  }

  Finder cta(String side) =>
      find.widgetWithText(FilledButton, 'Place $side Order');

  testWidgets('a previously saved short can still be closed from Portfolio',
      (tester) async {
    final store = MemoryTradingStore()
      ..saved = legacyShortAccount(DateTime.now());
    final market = await launch(tester, store: store);
    market.applyTick(const PriceTick(symbol: 'TCS', ltpPaise: 9000));
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text('Portfolio')));
    await tester.pumpAndSettle();
    expect(find.text('Short Qty 1'), findsOneWidget);
    expect(find.text('+₹10.00'), findsWidgets);
    final cover = find.widgetWithText(FilledButton, 'Cover short');
    await tester.ensureVisible(cover);
    await tester.tap(cover);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Cover'));
    await tester.pumpAndSettle();
    final account = Get.find<TradingRepository>().account!;
    expect(account.holdings, isEmpty);
    expect(account.walletPaise, 1501000);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text('Orders')));
    await tester.pumpAndSettle();
    expect(find.text('+₹10.00'), findsOneWidget);
    expect(find.text('COVER'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'ticket live estimates, quantity controls, and inline Buy validation',
      (tester) async {
    final market = await launch(tester);
    market.applyTick(const PriceTick(symbol: 'RELIANCE', ltpPaise: 294860));
    TradeRoute.open('RELIANCE');
    await tester.pumpAndSettle();
    final ticket = Get.find<TradeController>();
    final input = find.byType(TextField);
    expect(ticket.side, OrderSide.buy);
    expect(tester.widget<TextField>(input).controller!.text, '1');
    expect(find.text('₹2,948.60'), findsWidgets);
    expect(find.text('₹12,051.40'), findsOneWidget);

    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.pump();
    expect(tester.widget<TextField>(input).controller!.text, '2');
    expect(find.text('₹5,897.20'), findsOneWidget);

    final summary = find.byType(OrderSummary);
    final previous = tester.widget<OrderSummary>(summary);
    market.applyTick(const PriceTick(symbol: 'TCS', ltpPaise: 390000));
    await tester.pump();
    expect(tester.widget<OrderSummary>(summary), same(previous));

    market.applyTick(const PriceTick(symbol: 'RELIANCE', ltpPaise: 300123));
    await tester.pump();
    expect(find.text('₹3,001.23'), findsWidgets);
    expect(find.text('₹6,002.46'), findsOneWidget);
    expect(find.text('₹8,997.54'), findsOneWidget);

    await tester.tap(find.byTooltip('Decrease quantity'));
    await tester.pump();
    expect(tester.widget<TextField>(input).controller!.text, '1');
    await tester.tap(find.widgetWithText(ChoiceChip, '10'));
    await tester.pump();
    expect(tester.widget<TextField>(input).controller!.text, '10');
    expect(
      find.text(
          'Insufficient balance. You need ₹30,012.30 but have ₹15,000.00 available.'),
      findsOneWidget,
    );
    expect(tester.widget<FilledButton>(cta('Buy')).onPressed, isNull);

    await tester.enterText(input, '0');
    await tester.pump();
    expect(find.text('Enter a positive whole number.'), findsOneWidget);
    expect(tester.widget<FilledButton>(cta('Buy')).onPressed, isNull);
    await tester.tap(find.widgetWithText(ChoiceChip, '1'));
    await tester.pump();
    expect(tester.widget<FilledButton>(cta('Buy')).onPressed, isNotNull);

    await tester.tap(cta('Buy'));
    await tester.pumpAndSettle();
    expect(find.byType(OrderConfirmationView), findsOneWidget);
    expect(find.text('Order executed'), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);
    expect(find.text('₹3,001.23'), findsNWidgets(2));
    expect(find.text('₹11,998.77'), findsOneWidget);
    expect(ticket.isClosed, isTrue);
    await tester.tap(find.text('Back to Markets'));
    await tester.pumpAndSettle();
    expect(find.text('₹11,998.77'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'successful Sell confirms its fill and opens filtered order history',
      (tester) async {
    final market = await launch(tester);
    TradeRoute.open('TCS');
    await tester.pumpAndSettle();
    await tester.tap(cta('Buy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to Markets'));
    await tester.pumpAndSettle();

    market.applyTick(const PriceTick(symbol: 'TCS', ltpPaise: 430099));
    TradeRoute.open('TCS');
    await tester.pumpAndSettle();
    await tester.tap(find.text('SELL'));
    await tester.pumpAndSettle();
    expect(find.text('1 share'), findsOneWidget);
    final sellButton = tester.widget<FilledButton>(cta('Sell'));
    expect(sellButton.onPressed, isNotNull);
    expect(sellButton.style?.backgroundColor?.resolve({}), AppColors.loss);
    await tester.tap(cta('Sell'));
    await tester.pumpAndSettle();
    expect(find.byType(OrderConfirmationView), findsOneWidget);
    expect(find.text('SELL'), findsOneWidget);
    expect(find.text('₹4,300.99'), findsNWidgets(2));
    expect(find.text('₹15,187.39'), findsOneWidget);
    final account = Get.find<TradingRepository>().account!;
    expect(account.holdings, isEmpty);

    await tester.tap(find.text('View Orders'));
    await tester.pumpAndSettle();
    final history = find.byType(OrdersView);
    expect(find.text('Order History').hitTestable(), findsOneWidget);
    expect(find.descendant(of: history, matching: find.text('EXECUTED')),
        findsNWidgets(2));
    expect(
        tester.getTopLeft(find.byKey(ValueKey(account.orders.first.id))).dy,
        lessThan(tester
            .getTopLeft(find.byKey(ValueKey(account.orders.last.id)))
            .dy));

    await tester.tap(find.descendant(of: history, matching: find.text('Buy')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: history, matching: find.text('EXECUTED')),
        findsOneWidget);
    expect(find.descendant(of: history, matching: find.text('₹4,113.60')),
        findsNWidgets(2));
    expect(find.descendant(of: history, matching: find.text('₹4,300.99')),
        findsNothing);
    await tester.tap(find.descendant(of: history, matching: find.text('Sell')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: history, matching: find.text('₹4,300.99')),
        findsNWidgets(2));
    expect(find.descendant(of: history, matching: find.text('₹4,113.60')),
        findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('saving disables submission and a failure stays on the ticket',
      (tester) async {
    final gate = Completer<void>();
    final store = MemoryTradingStore()
      ..writeGate = gate
      ..failWrites = true;
    await launch(tester, store: store);
    TradeRoute.open('TCS');
    await tester.pumpAndSettle();
    await tester.tap(cta('Buy'));
    await tester.pump();
    final loading = find.widgetWithText(FilledButton, 'Placing order…');
    expect(tester.widget<FilledButton>(loading).onPressed, isNull);
    expect(find.byType(OrderConfirmationView), findsNothing);
    expect(Get.find<TradingRepository>().walletPaise, 1500000);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Could not save the order. Please try again.'),
        findsOneWidget);
    expect(find.byType(OrderConfirmationView), findsNothing);
    expect(tester.widget<FilledButton>(cta('Buy')).onPressed, isNotNull);
    expect(Get.find<TradingRepository>().account!.orders, isEmpty);
    expect(store.writes, 0);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Sell requires owned shares even when the wallet is funded',
      (tester) async {
    final market = await launch(tester, size: const Size(320, 640));
    TradeRoute.open('TCS');
    await tester.pumpAndSettle();
    final ticket = Get.find<TradeController>();
    expect(ticket.quote, same(market.requireQuote('TCS')));
    await tester.tap(find.text('SELL'));
    await tester.pumpAndSettle();
    expect(ticket.side, OrderSide.sell);
    final selector = tester.widget<SegmentedButton<OrderSide>>(
        find.byType(SegmentedButton<OrderSide>));
    expect(selector.style?.backgroundColor?.resolve({WidgetState.selected}),
        AppColors.loss);
    expect(selector.segments.map((segment) => segment.value),
        [OrderSide.buy, OrderSide.sell]);
    final sellButton = tester.widget<FilledButton>(cta('Sell'));
    expect(sellButton.onPressed, isNull);
    expect(sellButton.style?.backgroundColor?.resolve({WidgetState.disabled}),
        AppColors.loss.withValues(alpha: .10));
    await tester.scrollUntilVisible(
      find.text('No shares are available to sell.'),
      140,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('0 shares'), findsOneWidget);
    expect(Get.find<TradingRepository>().account!.orders, isEmpty);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('invalid and missing symbols show a recoverable ticket',
      (tester) async {
    await launch(tester);
    for (final argument in [null, 'UNKNOWN', 123]) {
      Get.toNamed<void>(TradeRoute.path, arguments: argument);
      await tester.pumpAndSettle();
      expect(find.textContaining('Stock unavailable'), findsOneWidget);
      expect(cta('Buy'), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('NSE Equities'), findsOneWidget);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
