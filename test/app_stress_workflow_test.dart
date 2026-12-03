import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trading_app/app/routes/trade_route.dart';
import 'package:trading_app/app/theme/app_text_styles.dart';
import 'package:trading_app/core/constants/app_colors.dart';
import 'package:trading_app/core/market/controllers/market_controller.dart';
import 'package:trading_app/core/market/market_price_format.dart';
import 'package:trading_app/core/market/models/price_tick.dart';
import 'package:trading_app/core/trading/order_side.dart';
import 'package:trading_app/core/trading/trading_repository.dart';
import 'package:trading_app/core/trading/trading_store.dart';
import 'package:trading_app/features/orders/widgets/order_details.dart';
import 'package:trading_app/features/portfolio/views/portfolio_view.dart';
import 'package:trading_app/features/portfolio/widgets/holding_row.dart';
import 'package:trading_app/features/trade/controllers/trade_controller.dart';
import 'package:trading_app/features/trade/widgets/quantity_control.dart';
import 'package:trading_app/features/watchlist/controllers/watchlist_controller.dart';
import 'package:trading_app/features/watchlist/data/watchlist_store.dart';
import 'package:trading_app/features/watchlist/views/watchlist_view.dart';
import 'package:trading_app/features/watchlist/widgets/stock_picker.dart';
import 'package:trading_app/main.dart' as app;

import 'features/watchlist/support/memory_watchlist_store.dart';
import 'support/memory_trading_store.dart';

const _stress = bool.fromEnvironment('TRADEFLOW_MARKET_STRESS');

Future<void> _frame(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 380));
  await tester.pump();
}

Future<void> _tab(WidgetTester tester, String tab) async {
  await tester.tap(find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(tab),
  ));
  await _frame(tester);
}

Future<MarketController> _launch(
  WidgetTester tester,
  Size size,
  MemoryTradingStore trading,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetViewInsets);
  Get.put<WatchlistStore>(MemoryWatchlistStore());
  Get.put<TradingStore>(trading);
  addTearDown(() => Get.delete<WatchlistStore>());
  addTearDown(() => Get.delete<TradingStore>());
  app.main();
  await tester.pump();
  await tester.pump();
  final market = Get.find<MarketController>();
  addTearDown(market.stop);
  return market;
}

Finder _button(String text) => find.widgetWithText(FilledButton, text);
Finder _stock(String symbol) => find.byKey(ValueKey(symbol)).hitTestable();

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _frame(tester);
}

void main() {
  testWidgets('headers fit on a narrow screen with enlarged system text',
      (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _launch(tester, const Size(320, 720), MemoryTradingStore());

    for (final (tab, heading, style) in [
      ('Watchlist', 'Watchlist', AppTextStyles.pageTitle),
      ('Portfolio', 'Holdings', AppTextStyles.sectionTitle),
      ('Orders', 'Order History', AppTextStyles.pageTitle),
      ('Markets', 'TradeFlow', AppTextStyles.pageTitle),
    ]) {
      await _tab(tester, tab);
      final title = find.text(heading).first;
      final context = tester.element(title);
      expect(tester.widget<Text>(title).style, style);
      expect(MediaQuery.textScalerOf(context).scale(22), 44);
      final bounds = tester.getRect(title);
      expect(bounds.left, greaterThanOrEqualTo(0));
      expect(bounds.right, lessThanOrEqualTo(320));
    }

    TradeRoute.open('TCS');
    await _frame(tester);
    expect(find.text('Live LTP').hitTestable(), findsOneWidget);
  });

  testWidgets('system Back returns to Markets and asks before exiting',
      (tester) async {
    await _launch(tester, const Size(390, 840), MemoryTradingStore());
    final platform =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var exitRequests = 0;
    platform.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') exitRequests++;
      return null;
    });
    addTearDown(
        () => platform.setMockMethodCallHandler(SystemChannels.platform, null));

    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await _frame(tester);
    }

    final prompt = find.text('Exit TradeFlow?');
    for (final tab in ['Watchlist', 'Portfolio', 'Orders']) {
      await _tab(tester, tab);
      await back();
      expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          0);
      expect(prompt, findsNothing);
      expect(exitRequests, 0);
    }

    await tester.tap(_stock('TCS'));
    await _frame(tester);
    expect(_button('Place Buy Order'), findsOneWidget);
    await back();
    expect(_button('Place Buy Order'), findsNothing);
    expect(prompt, findsNothing);

    await back();
    expect(prompt, findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await _frame(tester);
    expect(prompt, findsNothing);

    await back();
    expect(prompt, findsOneWidget);
    await back();
    expect(prompt, findsNothing);
    expect(exitRequests, 0);

    await back();
    await tester.tap(_button('Exit'));
    await _frame(tester);
    expect(exitRequests, 1);
  });

  testWidgets(
      'one feed advances all symbols across tabs and repeated ticket routes',
      (tester) async {
    final market =
        await _launch(tester, const Size(390, 840), MemoryTradingStore());
    final handles = {
      for (final stock in market.stocks)
        stock.symbol: market.requireQuote(stock.symbol)
    };

    Future<void> checkCadence() async {
      final lengths = handles.values
          .map((quote) => quote.price.historyPaise.length)
          .toList();
      expect(lengths.every((length) => length < 55), isTrue);
      await tester.pump(const Duration(seconds: 1));
      for (final (index, entry) in handles.entries.indexed) {
        expect(market.requireQuote(entry.key), same(entry.value));
        expect(entry.value.price.historyPaise.length - lengths[index],
            _stress ? 5 : 1);
      }
    }

    await checkCadence();
    for (final tab in ['Watchlist', 'Portfolio', 'Orders', 'Markets']) {
      await _tab(tester, tab);
      expect(Get.find<MarketController>(), same(market));
    }
    final closed = <TradeController>[];
    for (final symbol in ['TCS', 'RELIANCE', 'INFY']) {
      await tester.tap(_stock(symbol));
      await _frame(tester);
      final current = Get.find<TradeController>();
      expect(current.quote, same(handles[symbol]));
      expect(current.isClosed, isFalse);
      expect(closed, isNot(contains(current)));

      if (symbol == 'RELIANCE') await checkCadence();
      await tester.tap(find.byType(BackButton));
      await _frame(tester);
      expect(current.isClosed, isTrue);
      expect(Get.isRegistered<TradeController>(), isFalse);
      closed.add(current);
    }
    final last = handles.values.map((quote) => quote.price).toList();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    expect(market.isClosed, isTrue);
    expect(handles.values.map((quote) => quote.price), orderedEquals(last));
    expect(tester.takeException(), isNull);
  });

  testWidgets('hidden market rows do not flash on a live price update',
      (tester) async {
    final market =
        await _launch(tester, const Size(390, 840), MemoryTradingStore());
    await _tab(tester, 'Watchlist');
    final quote = market.requireQuote('TCS');
    market.applyTick(
        PriceTick(symbol: 'TCS', ltpPaise: quote.price.ltpPaise + 1));
    await tester.pump();
    final price = find.descendant(
      of: find.byKey(const ValueKey('TCS'), skipOffstage: false),
      matching: find.text(MarketPriceFormat.inr(quote.price.ltpPaise),
          skipOffstage: false),
      skipOffstage: false,
    );
    expect(DefaultTextStyle.of(tester.element(price)).style.color,
        AppColors.primaryText);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final width in [320.0, 360.0]) {
    testWidgets(
        'live watchlist, trading and orders workflow at ${width.toInt()}px',
        (tester) async {
      final trading = MemoryTradingStore();
      final market = await _launch(tester, Size(width, 640), trading);
      final repository = Get.find<TradingRepository>();
      final watchlists = Get.find<WatchlistController>();
      await _tab(tester, 'Watchlist');

      final selector = find.byKey(const ValueKey('watchlist-selector'));
      expect(tester.getTopLeft(find.text('Add stocks')).dy,
          greaterThan(tester.getBottomLeft(selector).dy));
      expect(find.text('Add stocks').hitTestable(), findsOneWidget);
      await tester.tap(find.byTooltip('New watchlist'));
      await _frame(tester);
      await tester.enterText(
          find.byType(TextField).hitTestable(), 'Stress list');
      await tester.tap(_button('Create'));
      await _frame(tester);
      final activeId = watchlists.active!.id;

      await _tapVisible(tester, find.text('Add stocks').hitTestable());
      final picker = find.byType(StockPicker);
      final search =
          find.descendant(of: picker, matching: find.byType(TextField));
      await tester.enterText(search, 'TCS');
      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      await _frame(tester);
      expect(search.hitTestable(), findsOneWidget);
      final checkbox =
          find.descendant(of: picker, matching: find.byType(Checkbox));
      await tester.tap(checkbox.hitTestable());
      await tester.pump();
      await tester.tap(_button('Add Selected (1)').hitTestable());
      tester.view.resetViewInsets();
      await _frame(tester);
      expect(watchlists.active!.symbols, ['TCS']);

      final dropdown = find.descendant(
        of: find.byType(WatchlistView),
        matching: find.byKey(const ValueKey('watchlist-selector')),
      );
      await tester.tap(dropdown);
      await _frame(tester);
      final trigger = tester.getRect(dropdown);
      final option = tester.getRect(find.byType(MenuItemButton).first);
      expect(
          find.descendant(
              of: dropdown, matching: find.byIcon(Icons.keyboard_arrow_up)),
          findsOneWidget);
      expect(option.top, greaterThan(trigger.bottom));
      expect(
          option.left - trigger.left, closeTo(trigger.right - option.right, 1));
      await tester.tap(find.text('Favorites (0)').last);
      await _frame(tester);
      expect(watchlists.active!.id, isNot(activeId));
      expect(
          find.descendant(
              of: dropdown, matching: find.byIcon(Icons.keyboard_arrow_down)),
          findsOneWidget);
      await tester.tap(dropdown);
      await _frame(tester);
      await tester.tap(find.text('Stress list (1)').last);
      await _frame(tester);
      expect(watchlists.active!.id, activeId);

      await _tapVisible(tester, _stock('TCS'));
      final quantity = find.descendant(
        of: find.byType(QuantityControl),
        matching: find.byType(TextField),
      );
      await tester.enterText(quantity, '-1');
      tester.view.viewInsets = const FakeViewPadding(bottom: 290);
      await _frame(tester);
      await tester.ensureVisible(quantity);
      await tester.pump();
      expect(quantity.hitTestable(), findsOneWidget);
      expect(find.text('Enter a positive whole number.'), findsOneWidget);
      expect(tester.widget<FilledButton>(_button('Place Buy Order')).onPressed,
          isNull);
      await tester.enterText(quantity, '1');
      tester.view.resetViewInsets();
      await _frame(tester);

      final gate = Completer<void>();
      trading.writeGate = gate;
      final executionPrice = market.requireQuote('TCS').price.ltpPaise;
      await tester.tap(_button('Place Buy Order'));
      await _frame(tester);
      expect(_button('Placing order…'), findsOneWidget);
      final before = market.requireQuote('TCS').price;
      await tester.tap(_button('Placing order…'));
      await tester.pump(const Duration(seconds: 1));
      expect(market.requireQuote('TCS').price, isNot(same(before)));
      expect(repository.account!.orders, isEmpty);
      gate.complete();
      await _frame(tester);
      expect(find.text('Order executed'), findsOneWidget);
      expect(repository.account!.orders, hasLength(1));
      expect(repository.account!.orders.single.pricePaise, executionPrice);
      expect(repository.account!.holdings['TCS']!.quantity, 1);

      await _tapVisible(tester, find.text('View Orders'));
      final detail =
          tester.widget<OrderDetails>(find.byType(OrderDetails).first);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<OrderDetails>(find.byType(OrderDetails).first),
          same(detail));
      await _tab(tester, 'Portfolio');
      final holding = find.byType(HoldingRow);
      await tester.scrollUntilVisible(
        holding,
        120,
        scrollable: find.descendant(
          of: find.byType(PortfolioView),
          matching: find.byType(Scrollable),
        ),
      );
      await _tapVisible(tester, holding);
      expect(
          Get.find<TradeController>().quote, same(market.requireQuote('TCS')));
      await tester.tap(find.text('SELL'));
      await _frame(tester);
      await tester.tap(_button('Place Sell Order').hitTestable());
      await _frame(tester);
      expect(repository.account!.holdings, isEmpty);
      expect(repository.account!.orders.map((order) => order.side),
          [OrderSide.sell, OrderSide.buy]);
      await tester.tap(find.byType(BackButton));
      await _frame(tester);
      expect(find.text('You don’t own any stocks yet').hitTestable(),
          findsOneWidget);

      await _tab(tester, 'Watchlist');
      await tester.tap(find.byTooltip('Manage watchlists'));
      await _frame(tester);
      await tester.tap(find.byTooltip('Delete Stress list'));
      await _frame(tester);
      await tester.tap(_button('Delete'));
      await _frame(tester);
      expect(watchlists.active!.name, 'Favorites');
      await watchlists.pendingSave;

      await _tab(tester, 'Markets');
      expect(find.text('TradeFlow').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
