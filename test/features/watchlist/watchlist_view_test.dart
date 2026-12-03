import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trading_app/app/routes/app_pages.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/core/constants/app_colors.dart';
import 'package:trading_app/core/market/controllers/market_controller.dart';
import 'package:trading_app/core/market/models/price_tick.dart';
import 'package:trading_app/core/market/services/mock_market_feed.dart';
import 'package:trading_app/core/trading/trading_repository.dart';
import 'package:trading_app/features/markets/widgets/stock_row.dart';
import 'package:trading_app/features/trade/views/trade_view.dart';
import 'package:trading_app/features/watchlist/controllers/watchlist_controller.dart';
import 'package:trading_app/features/watchlist/views/watchlist_view.dart';

import 'support/memory_watchlist_store.dart';
import '../../support/memory_trading_store.dart';

void main() {
  late MarketController market;
  late WatchlistController watchlists;
  late MemoryWatchlistStore store;

  Future<void> launch(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    market =
        Get.put<MarketController>(MarketController(feed: MockMarketFeed()));
    market.stop();
    final trading = Get.put(TradingRepository(MemoryTradingStore()));
    await trading.ready;
    store = MemoryWatchlistStore();
    watchlists = Get.put<WatchlistController>(WatchlistController(
      store: store,
      validSymbols: market.stocks.map((stock) => stock.symbol),
    ));
    await watchlists.ready;
    await tester.pumpWidget(GetMaterialApp(
      theme: AppTheme.light,
      home: const Scaffold(body: SafeArea(child: WatchlistView())),
      getPages: AppPages.pages,
    ));
    await tester.pumpAndSettle();
  }

  tearDown(() {
    Get.reset();
  });

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    Get.delete<WatchlistController>(force: true);
    Get.delete<MarketController>(force: true);
    expect(tester.takeException(), isNull);
  }

  Finder row(String symbol) => find.byKey(ValueKey(symbol));
  Finder inRow(String symbol, Finder child) =>
      find.descendant(of: row(symbol), matching: child);

  testWidgets('watchlist controls and stock rows share the same alignment',
      (tester) async {
    await launch(tester);
    watchlists.addStocks(watchlists.active!.id, ['TCS']);
    await tester.pumpAndSettle();

    final selector = find.byKey(const ValueKey('watchlist-selector'));
    final selectorBounds = tester.getRect(selector);
    final stockBounds = tester.getRect(row('TCS'));
    final create = find.byTooltip('New watchlist');
    final manage = find.byTooltip('Manage watchlists');
    final stocks = find.text('Stocks');
    final add = find.ancestor(
      of: find.text('Add stocks'),
      matching: find.byWidgetPredicate((widget) => widget is TextButton),
    );
    final title = tester.getRect(find.text('Watchlist'));
    expect(title.left, selectorBounds.left + 6);
    expect(tester.getCenter(create).dy, title.center.dy);
    expect(tester.getCenter(manage).dy, title.center.dy);
    expect(tester.getRect(stocks).left, selectorBounds.left);
    expect(tester.getRect(add).top - selectorBounds.bottom, 8);
    expect(stockBounds.left, selectorBounds.left);
    expect(stockBounds.right, selectorBounds.right);
    final menuIcon = tester.getRect(find.byIcon(Icons.more_vert));
    expect(tester.getRect(manage).right, selectorBounds.right);
    expect(menuIcon.right, selectorBounds.right);
    expect(selectorBounds.right - tester.getRect(create).right, 40);
    expect(menuIcon.left - tester.getRect(create).right, 14);
    expect(tester.getSize(manage).height, greaterThanOrEqualTo(48));
    expect(tester.getCenter(find.byIcon(Icons.keyboard_arrow_down)).dx,
        tester.getCenter(find.byTooltip('Remove TCS')).dx);
    await unmount(tester);
  });

  testWidgets(
      'creates a list, searches the picker and adds multiple selections',
      (tester) async {
    await launch(tester);
    expect(find.text('Your watchlist is empty'), findsOneWidget);

    await tester.tap(find.byTooltip('New watchlist'));
    await tester.pumpAndSettle();
    final cancel = find.widgetWithText(OutlinedButton, 'Cancel');
    final create = find.widgetWithText(FilledButton, 'Create');
    expect(cancel, findsOneWidget);
    final cancelBounds = tester.getRect(cancel);
    final createBounds = tester.getRect(create);
    final fieldBounds = tester.getRect(find.byType(TextFormField));
    expect(cancelBounds.size, createBounds.size);
    expect(createBounds.left - cancelBounds.right, 12);
    expect(cancelBounds.left, fieldBounds.left);
    expect(createBounds.right, fieldBounds.right);

    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(find.text('Enter a watchlist name.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Technology');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Technology (0)'), findsOneWidget);

    await tester.tap(find.text('Add stocks'));
    await tester.pumpAndSettle();
    final search = find.byType(TextField);
    await tester.enterText(search, ' tatA ');
    await tester.pumpAndSettle();
    expect(find.text('TCS'), findsOneWidget);
    expect(find.text('RELIANCE'), findsNothing);
    market.applyTick(const PriceTick(symbol: 'TCS', ltpPaise: 415075));
    await tester.pumpAndSettle();
    expect(find.text('₹4,150.75'), findsOneWidget);

    await tester.tap(find.byType(Checkbox));
    await tester.enterText(search, 'iNfY');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Selected (2)'));
    await tester.pumpAndSettle();
    expect(watchlists.active!.symbols, ['TCS', 'INFY']);
    expect(row('TCS'), findsOneWidget);
    expect(row('INFY'), findsOneWidget);

    await tester.tap(find.text('Add stocks'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'tcs');
    await tester.pumpAndSettle();
    expect(find.text('Added'), findsOneWidget);
    final added = tester.widget<Checkbox>(find.byType(Checkbox));
    expect(added.value, isTrue);
    expect(added.onChanged, isNull);
    await tester.tap(find.byTooltip('Close stock picker'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Remove TCS'));
    await tester.pumpAndSettle();
    expect(row('TCS'), findsNothing);
    expect(find.byType(TradeView), findsNothing);

    await tester.tap(inRow('INFY', find.text('INFY')));
    await tester.pumpAndSettle();
    expect(find.byType(TradeView), findsOneWidget);
    expect(find.text('INFY'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await unmount(tester);
  });

  testWidgets('drag persists order and price updates follow the symbol',
      (tester) async {
    await launch(tester);
    final id = watchlists.active!.id;
    watchlists.addStocks(id, ['TCS', 'INFY', 'LT']);
    await tester.pumpAndSettle();

    final handle = find.byTooltip('Reorder TCS');
    final from = tester.getCenter(handle);
    final end = tester.getBottomLeft(row('LT')).dy;
    final gesture = await tester.startGesture(from);
    await tester.pump();
    await gesture.moveBy(const Offset(0, 22));
    await tester.pump(const Duration(milliseconds: 250));
    await gesture.moveTo(Offset(from.dx, end + 64));
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(watchlists.active!.symbols, ['INFY', 'LT', 'TCS']);
    expect(find.byType(TradeView), findsNothing);

    await watchlists.pendingSave;
    final restored = WatchlistController(
      store: store,
      validSymbols: market.stocks.map((stock) => stock.symbol),
    );
    await restored.ready;
    expect(restored.active!.symbols, ['INFY', 'LT', 'TCS']);

    final untouchedPrice = inRow('INFY', find.text('₹1,861.51'));
    final originalPrice = tester.widget<Text>(untouchedPrice);
    expect(
      inRow(
          'TCS',
          find.byWidgetPredicate(
              (widget) => widget is CustomPaint && widget.painter != null)),
      findsNothing,
    );
    final rowTap = tester.widget<InkWell>(find.descendant(
      of: inRow('TCS', find.byType(StockRow)),
      matching: find.byType(InkWell),
    ));
    expect(rowTap.splashFactory, NoSplash.splashFactory);
    final writesBeforeTick = store.writes;
    market.applyTick(const PriceTick(symbol: 'TCS', ltpPaise: 420000));
    await tester.pump();
    expect(inRow('TCS', find.text('₹4,200.00')), findsOneWidget);
    expect(inRow('INFY', find.text('₹4,200.00')), findsNothing);
    expect(tester.widget<Text>(untouchedPrice), same(originalPrice));
    expect(
      inRow(
          'TCS',
          find.byWidgetPredicate((widget) =>
              widget is ColoredBox &&
              widget.color == AppColors.profit.withValues(alpha: .14))),
      findsNothing,
    );
    expect(store.writes, writesBeforeTick);
    await unmount(tester);
  });

  testWidgets(
      'switches between lists with the same live quote and manages lists',
      (tester) async {
    await launch(tester);
    final favorites = watchlists.active!.id;
    watchlists.addStocks(favorites, ['TCS']);
    final tech = watchlists.create('Tech')!;
    watchlists.addStocks(tech, ['TCS']);
    market.applyTick(const PriceTick(symbol: 'TCS', ltpPaise: 419999));
    await tester.pumpAndSettle();
    expect(inRow('TCS', find.text('₹4,199.99')), findsOneWidget);

    final selector = find.byKey(const ValueKey('watchlist-selector'));
    await tester.tap(selector);
    await tester.pumpAndSettle();
    expect(find.descendant(of: selector, matching: find.text('Tech (1)')),
        findsOneWidget);
    expect(
        find.descendant(
            of: find.byType(MenuItemButton),
            matching: find.byIcon(Icons.check)),
        findsOneWidget);
    await tester.tap(find.text('Favorites (1)').last);
    await tester.pumpAndSettle();
    expect(watchlists.active!.id, favorites);
    expect(inRow('TCS', find.text('₹4,199.99')), findsOneWidget);

    await tester.tap(find.byTooltip('Manage watchlists'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Rename Tech'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Growth');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(watchlists.lists.last.name, 'Growth');

    await tester.tap(find.byTooltip('Manage watchlists'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete Growth'));
    await tester.pumpAndSettle();
    expect(find.text('Delete watchlist?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(watchlists.lists, hasLength(1));
    await unmount(tester);
  });
}
