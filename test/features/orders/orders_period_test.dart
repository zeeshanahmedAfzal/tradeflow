import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trading_app/core/market/controllers/market_controller.dart';
import 'package:trading_app/core/market/models/price_tick.dart';
import 'package:trading_app/core/trading/order_side.dart';
import 'package:trading_app/core/trading/trading_repository.dart';
import 'package:trading_app/core/trading/trading_store.dart';
import 'package:trading_app/features/trade/services/order_execution.dart';
import 'package:trading_app/features/watchlist/data/watchlist_store.dart';
import 'package:trading_app/main.dart' as app;

import '../../support/memory_trading_store.dart';
import '../watchlist/support/memory_watchlist_store.dart';

void main() {
  testWidgets('today shows realized P&L from positions bought on earlier dates',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Get.put<TradingStore>(MemoryTradingStore());
    Get.put<WatchlistStore>(MemoryWatchlistStore());
    addTearDown(() => Get.delete<TradingStore>());
    addTearDown(() => Get.delete<WatchlistStore>());
    app.main();
    await tester.pump();
    await tester.pump();
    final market = Get.find<MarketController>()..stop();
    final repository = Get.find<TradingRepository>();
    final today = DateTime.now();
    final yesterday = DateTime(today.year, today.month, today.day - 1, 23, 59);
    var fillTime = yesterday;
    final execution = OrderExecution(market, repository, now: () => fillTime);
    void price(int paise) =>
        market.applyTick(PriceTick(symbol: 'TCS', ltpPaise: paise));
    Future<void> fill(OrderSide side, String quantity) =>
        execution.place(symbol: 'TCS', side: side, input: quantity);

    price(10000);
    await fill(OrderSide.buy, '2');
    price(10001);
    await fill(OrderSide.buy, '1');
    price(11000);
    await fill(OrderSide.sell, '1');
    fillTime = DateTime(today.year, today.month, today.day);
    price(12000);
    await fill(OrderSide.sell, '2');
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text('Orders')));
    await tester.pumpAndSettle();

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Realized P&L'), findsOneWidget);
    expect(find.text('+₹39.99'), findsOneWidget);
    expect(find.text('SELL').hitTestable(), findsOneWidget);
    expect(find.text('BUY').hitTestable(), findsNothing);
    await tester.tap(find.text('Buy').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('+₹39.99'), findsOneWidget);

    Future<void> selectDateFilter(String label) async {
      await tester.tap(find.byTooltip('Filter orders by date'));
      await tester.pumpAndSettle();
      final item = find.ancestor(
        of: find.text(label),
        matching:
            find.byWidgetPredicate((widget) => widget is CheckedPopupMenuItem),
      );
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    await selectDateFilter('Custom dates');
    final picker = find.byType(DateRangePickerDialog);
    final calendar =
        find.descendant(of: picker, matching: find.byType(Scaffold));
    final bounds = tester.getRect(calendar);
    expect(bounds.left, greaterThanOrEqualTo(16));
    expect(bounds.right, lessThanOrEqualTo(374));
    expect(bounds.center.dy, closeTo(400, 1));
    expect(bounds.height, lessThanOrEqualTo(540));
    final localizations = MaterialLocalizations.of(tester.element(picker));
    await tester.tap(find.byTooltip(localizations.inputDateModeButtonLabel));
    await tester.pumpAndSettle();
    final dates = find.descendant(of: picker, matching: find.byType(TextField));
    final date = localizations.formatCompactDate(yesterday);
    await tester.enterText(dates.at(0), date);
    await tester.enterText(dates.at(1), date);
    await tester.tap(find.text(localizations.okButtonLabel));
    await tester.pumpAndSettle();
    expect(picker, findsNothing);
    expect(find.text('+₹10.00'), findsOneWidget);
    expect(find.text('BUY').hitTestable(), findsWidgets);

    await selectDateFilter('Today');
    expect(find.text('+₹39.99'), findsOneWidget);
    expect(find.text('BUY').hitTestable(), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
