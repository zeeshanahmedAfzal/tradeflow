import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trading_app/core/constants/app_colors.dart';
import 'package:trading_app/core/market/controllers/market_controller.dart';
import 'package:trading_app/core/market/models/price_tick.dart';
import 'package:trading_app/core/trading/order_side.dart';
import 'package:trading_app/core/trading/trading_repository.dart';
import 'package:trading_app/core/trading/trading_store.dart';
import 'package:trading_app/features/portfolio/views/portfolio_view.dart';
import 'package:trading_app/features/portfolio/widgets/holding_row.dart';
import 'package:trading_app/features/trade/services/order_execution.dart';
import 'package:trading_app/features/watchlist/data/watchlist_store.dart';
import 'package:trading_app/main.dart' as app;

import '../../support/memory_trading_store.dart';
import '../watchlist/support/memory_watchlist_store.dart';

void main() {
  late MemoryTradingStore store;
  late MarketController market;
  late TradingRepository repository;
  late OrderExecution execution;

  Future<void> launch(WidgetTester tester, double width) async {
    await tester.binding.setSurfaceSize(Size(width, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    store = MemoryTradingStore();
    Get.put<TradingStore>(store);
    Get.put<WatchlistStore>(MemoryWatchlistStore());
    addTearDown(() => Get.delete<TradingStore>());
    addTearDown(() => Get.delete<WatchlistStore>());
    app.main();
    await tester.pump();
    await tester.pump();
    market = Get.find<MarketController>()..stop();
    repository = Get.find<TradingRepository>();
    execution = OrderExecution(market, repository);
    await tester.tap(find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Portfolio'),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> trade(OrderSide side, int quantity) => execution.place(
        symbol: 'TCS',
        side: side,
        input: quantity.toString(),
      );
  void tick(int price) =>
      market.applyTick(PriceTick(symbol: 'TCS', ltpPaise: price));
  Finder detail(String text) =>
      find.descendant(of: find.byType(AlertDialog), matching: find.text(text));
  final confirm = find.widgetWithText(FilledButton, 'Confirm Sell');
  final close = find.widgetWithText(FilledButton, 'Close');

  testWidgets('close all confirms and saves every sell together',
      (tester) async {
    await launch(tester, 360);
    final sort = find.byKey(const ValueKey('holdings-sort'));
    expect(sort, findsNothing);
    tick(10000);
    await trade(OrderSide.buy, 2);
    market.applyTick(const PriceTick(symbol: 'ITC', ltpPaise: 20000));
    await execution.place(symbol: 'ITC', side: OrderSide.buy, input: '3');
    await tester.pumpAndSettle();

    await tester.ensureVisible(sort);
    await tester.tap(sort);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Close all position'));
    await tester.pumpAndSettle();
    expect(detail('Close all positions?'), findsOneWidget);
    await tester.tap(detail('Cancel'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: sort, matching: find.text('P&L (₹)')),
        findsOneWidget);
    expect(repository.account!.holdings, hasLength(2));
    expect(store.writes, 2);

    await tester.tap(sort);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, 'Close all position'));
    await tester.pumpAndSettle();
    final confirmAll = find.widgetWithText(FilledButton, 'Close all positions');
    tick(11001);
    market.applyTick(const PriceTick(symbol: 'ITC', ltpPaise: 19501));
    store.failWrites = true;
    await tester.tap(confirmAll);
    await tester.pumpAndSettle();
    expect(repository.account!.holdings, hasLength(2));
    expect(store.writes, 2);
    expect(
        detail('Could not save the order. Please try again.'), findsOneWidget);

    store.failWrites = false;
    await tester.tap(confirmAll);
    await tester.pumpAndSettle();
    expect(detail('All positions closed'), findsOneWidget);
    expect(store.writes, 3);
    final account = repository.account!;
    expect(account.holdings, isEmpty);
    expect(account.walletPaise, 1500505);
    expect(account.orders.take(2).map((order) => order.side),
        everyElement(OrderSide.sell));
    expect({
      for (final order in account.orders.take(2)) order.symbol: order.pricePaise
    }, {
      'TCS': 11001,
      'ITC': 19501
    });
    await tester.tap(detail('Done'));
    await tester.pumpAndSettle();
    expect(sort, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  Future<void> openClose(WidgetTester tester) async {
    await tester.scrollUntilVisible(close, 100,
        scrollable: find.descendant(
          of: find.byType(PortfolioView),
          matching: find.byType(Scrollable),
        ));
    await tester.pump();
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(detail('Current LTP'), findsOneWidget);
    expect(confirm.hitTestable(), findsOneWidget);
  }

  testWidgets('holding has a full-width red Close button and no overflow menu',
      (tester) async {
    await launch(tester, 360);
    await trade(OrderSide.buy, 1);
    await tester.pumpAndSettle();

    expect(close, findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(HoldingRow),
            matching: find.byIcon(Icons.more_vert)),
        findsNothing);
    await tester.ensureVisible(close);
    await tester.pumpAndSettle();
    final row = tester.getRect(find.byType(HoldingRow));
    final button = tester.getRect(close);
    expect(button.left, row.left + 16);
    expect(button.right, row.right - 16);
    expect(button.top,
        greaterThan(tester.getBottomLeft(find.text('Market value')).dy));
    expect(
        tester.widget<FilledButton>(close).style?.backgroundColor?.resolve({}),
        AppColors.loss);

    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(confirm.hitTestable(), findsOneWidget);
    expect(repository.availableShares('TCS'), 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final (width, quantity) in [(320.0, 1), (360.0, 3)]) {
    testWidgets(
        'closes $quantity shares with live proceeds at ${width.toInt()}px',
        (tester) async {
      await launch(tester, width);
      expect(close, findsNothing);
      tick(10000);
      await trade(OrderSide.buy, quantity);
      await tester.pumpAndSettle();

      await openClose(tester);
      expect(detail('Tata Consultancy Services'), findsOneWidget);
      expect(detail('$quantity'), findsOneWidget);
      expect(detail('₹100.00'), findsWidgets);
      final cancel = find.widgetWithText(OutlinedButton, 'Cancel');
      final cancelBounds = tester.getRect(cancel);
      final confirmBounds = tester.getRect(confirm);
      expect(cancelBounds.width, confirmBounds.width);
      expect(cancelBounds.left, tester.getRect(detail('Quantity')).left);
      expect(
          confirmBounds.right, tester.getRect(detail('₹100.00').first).right);
      expect(confirmBounds.left - cancelBounds.right, 8);
      expect(
          tester
              .widget<FilledButton>(confirm)
              .style
              ?.backgroundColor
              ?.resolve({}),
          AppColors.loss);
      await tester.tap(cancel);
      await tester.pumpAndSettle();
      expect(repository.availableShares('TCS'), quantity);
      expect(store.writes, 1);

      await openClose(tester);
      tick(11000);
      await tester.pumpAndSettle();
      expect(detail('₹110.00'), findsWidgets);
      // The feed advances again before Flutter repaints the reviewed estimate.
      tick(12000);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(detail('Position Closed'), findsOneWidget);
      expect(detail('₹120.00'), findsWidgets);
      final order = repository.account!.orders.first;
      expect(order.side, OrderSide.sell);
      expect(order.quantity, quantity);
      expect(order.totalPaise, 12000 * quantity);
      expect(repository.walletPaise, 1500000 + 2000 * quantity);
      expect(repository.availableShares('TCS'), 0);
      await tester.tap(detail('Done'));
      await tester.pumpAndSettle();
      expect(find.text('You don’t own any stocks yet'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
      'partial and full external sales invalidate the reviewed position',
      (tester) async {
    await launch(tester, 360);
    await trade(OrderSide.buy, 3);
    await tester.pumpAndSettle();
    await openClose(tester);
    await trade(OrderSide.sell, 1);
    await tester.pumpAndSettle();
    expect(detail('This position changed. Reopen Close Position to review it.'),
        findsOneWidget);
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tester.tap(detail('Cancel'));
    await tester.pumpAndSettle();

    await openClose(tester);
    expect(detail('2'), findsOneWidget);
    await trade(OrderSide.sell, 2);
    await tester.pumpAndSettle();
    expect(detail('This position is already closed.'), findsOneWidget);
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    expect(repository.account!.orders, hasLength(3));
    await tester.tap(detail('Cancel'));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'rapid taps save once and a failed save leaves the position intact',
      (tester) async {
    await launch(tester, 360);
    tick(10000);
    await trade(OrderSide.buy, 3);
    await trade(OrderSide.sell, 1);
    await tester.pumpAndSettle();
    await openClose(tester);
    final original = repository.account;
    final saved = store.saved;
    final gate = Completer<void>();
    store
      ..writeGate = gate
      ..failWrites = true;
    await tester.tap(confirm);
    await tester.tap(confirm);
    await tester.pump();
    expect(detail('Closing…'), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(
        detail('Could not save the order. Please try again.'), findsOneWidget);
    expect(repository.account, same(original));
    expect(store.saved, same(saved));

    store.failWrites = false;
    await tester.tap(confirm);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(detail('Position Closed'), findsOneWidget);
    expect(repository.account!.orders.first.quantity, 2);
    expect(store.writes, 3);
    expect(repository.availableShares('TCS'), 0);
    await tester.tap(detail('Done'));
    await tester.pumpAndSettle();
    tick(12500);
    await trade(OrderSide.buy, 1);
    await tester.pumpAndSettle();
    expect(repository.account!.holdings['TCS']!.averagePaise, 12500);
    expect(repository.availableShares('TCS'), 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
