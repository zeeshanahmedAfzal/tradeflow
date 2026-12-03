import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:trading_app/core/market/controllers/market_controller.dart';
import 'package:trading_app/core/market/models/price_tick.dart';
import 'package:trading_app/core/market/services/mock_market_feed.dart';
import 'package:trading_app/core/trading/order_side.dart';
import 'package:trading_app/core/trading/trading_account.dart';
import 'package:trading_app/core/trading/trading_repository.dart';
import 'package:trading_app/core/trading/trading_store.dart';
import 'package:trading_app/features/orders/models/executed_order.dart';
import 'package:trading_app/features/portfolio/controllers/portfolio_controller.dart';
import 'package:trading_app/features/trade/services/order_execution.dart';

import '../../support/memory_trading_store.dart';
import '../../support/legacy_short_account.dart';

Matcher failure(String text) => isA<OrderFailure>()
    .having((error) => error.message, 'message', contains(text));

void main() {
  late MemoryTradingStore store;
  late TradingRepository repository;
  late MarketController market;
  late OrderExecution execution;
  final timestamp = DateTime.utc(2026, 12, 1, 8);
  setUp(() async {
    store = MemoryTradingStore();
    repository = TradingRepository(store);
    await repository.ready;
    market = MarketController(feed: MockMarketFeed());
    execution = OrderExecution(market, repository, now: () => timestamp);
  });

  void tick(int price) =>
      market.applyTick(PriceTick(symbol: 'TCS', ltpPaise: price));
  Future<OrderReceipt> place(OrderSide side, String input) =>
      execution.place(symbol: 'TCS', side: side, input: input);

  test('new shorts are blocked even when there are enough funds', () async {
    tick(10001);
    await expectLater(place(OrderSide.short, '1'),
        throwsA(failure('Opening short positions is unavailable')));
    expect(repository.account!.orders, isEmpty);
    expect(repository.walletPaise, 1500000);
    expect(store.writes, 0);
  });

  test('a saved short can be covered with exact gains and losses', () async {
    store.saved = legacyShortAccount(timestamp, quantity: 3, price: 10001);
    repository = TradingRepository(store);
    await repository.ready;
    execution = OrderExecution(market, repository, now: () => timestamp);
    expect(repository.walletPaise, 1469997);
    final short = repository.account!.holdings['TCS']!;
    expect(short.isShort, isTrue);
    expect(short.quantity, 3);
    final restored = TradingRepository(store);
    await restored.ready;
    expect(restored.account!.holdings['TCS']!.isShort, isTrue);
    expect(restored.account!.orders.single.side, OrderSide.short);
    expect(restored.walletPaise, 1469997);
    await expectLater(
        place(OrderSide.sell, '1'), throwsA(failure('No shares')));
    await expectLater(place(OrderSide.cover, '4'), throwsA(failure('up to 3')));
    await expectLater(place(OrderSide.buy, '1'), throwsA(failure('Cover')));
    tick(9000);
    await place(OrderSide.cover, '1');
    expect(repository.walletPaise, 1480999);
    expect(repository.account!.holdings['TCS']!.quantity, 2);
    tick(11001);
    await execution.closePosition(repository.account!.holdings['TCS']!);
    expect(repository.walletPaise, 1499001);
    expect(repository.account!.holdings, isEmpty);
    expect(repository.account!.orders.map((order) => order.side),
        [OrderSide.cover, OrderSide.cover, OrderSide.short]);
  });

  test('close all sells owned shares and covers shorts in one write', () async {
    store.saved = legacyShortAccount(timestamp);
    repository = TradingRepository(store);
    await repository.ready;
    execution = OrderExecution(market, repository, now: () => timestamp);
    await execution.place(symbol: 'ITC', side: OrderSide.buy, input: '1');
    tick(9000);
    await execution
        .closeAllPositions(repository.account!.holdings.values.toList());
    expect(repository.account!.holdings, isEmpty);
    expect(repository.walletPaise, 1501000);
    expect(repository.account!.orders.take(2).map((order) => order.side),
        [OrderSide.sell, OrderSide.cover]);
    expect(store.writes, 2);
  });

  test(
      'buy and sell use the latest exact paise price, with newest first history',
      () async {
    expect(repository.account!.walletPaise, 1500000);
    expect(repository.account!.orders, isEmpty);
    expect(repository.account!.holdings, isEmpty);
    tick(400001);
    final buy = await place(OrderSide.buy, '2');
    expect(buy.order.pricePaise, 400001);
    expect(buy.order.totalPaise, 800002);
    expect(buy.order.executedAt, timestamp);
    expect(buy.order.status, OrderStatus.executed);
    expect(buy.order.companyName, 'Tata Consultancy Services');
    expect(buy.walletPaise, 699998);
    expect(repository.account!.holdings['TCS']!.quantity, 2);

    tick(410003);
    final sell = await place(OrderSide.sell, '1');
    expect(sell.order.pricePaise, 410003);
    expect(sell.order.totalPaise, 410003);
    expect(sell.walletPaise, 1110001);
    expect(repository.account!.holdings['TCS']!.averagePaise, 400001);
    expect(repository.account!.orders, [sell.order, buy.order]);
    expect(sell.order.id, isNot(buy.order.id));
    expect(store.writes, 2);
  });

  test(
      'successive buys round weighted cost half-up and partial sells preserve it',
      () async {
    tick(10001);
    await place(OrderSide.buy, '1');
    tick(10002);
    await place(OrderSide.buy, '1');
    final holding = repository.account!.holdings['TCS']!;
    expect(holding.quantity, 2);
    expect(holding.averagePaise, 10002);
    expect(holding.investedPaise, 20003);

    tick(11011);
    await place(OrderSide.sell, '1');
    final remaining = repository.account!.holdings['TCS']!;
    expect(remaining.quantity, 1);
    expect(remaining.averagePaise, 10002);
    expect(remaining.investedPaise, 10002);
    await place(OrderSide.sell, '1');
    expect(repository.account!.holdings, isEmpty);
  });

  test('close uses the latest price and rejects a second close', () async {
    tick(10001);
    await place(OrderSide.buy, '3');
    final reviewed = repository.account!.holdings['TCS']!;
    tick(11001);
    final receipt = await execution.closePosition(reviewed);
    expect(receipt.order.quantity, 3);
    expect(receipt.order.pricePaise, 11001);
    expect(receipt.order.totalPaise, 33003);
    expect(receipt.walletPaise, 1503000);
    expect(repository.account!.holdings, isEmpty);
    await expectLater(
        execution.closePosition(reviewed), throwsA(failure('already closed')));
    expect(repository.account!.orders, hasLength(2));
  });

  test('close rejects a changed or re-bought position until reviewed',
      () async {
    tick(12345);
    await place(OrderSide.buy, '2');
    final reviewed = repository.account!.holdings['TCS']!;
    await place(OrderSide.sell, '1');
    final partial = repository.account;
    await expectLater(execution.closePosition(reviewed),
        throwsA(failure('position changed')));
    expect(repository.account, same(partial));
    await execution.closePosition(repository.account!.holdings['TCS']!);
    await place(OrderSide.buy, '2');
    final reopened = repository.account;
    await expectLater(execution.closePosition(reviewed),
        throwsA(failure('position changed')));
    expect(repository.account, same(reopened));
  });

  test('close handles positions larger than the manual order limit', () async {
    tick(1);
    await place(OrderSide.buy, '1000000');
    await place(OrderSide.buy, '100000');
    final receipt =
        await execution.closePosition(repository.account!.holdings['TCS']!);
    expect(receipt.order.quantity, 1100000);
    expect(receipt.order.totalPaise, 1100000);
    expect(receipt.walletPaise, 1500000);
    expect(repository.account!.holdings, isEmpty);
  });

  test('close all rejects the whole batch if a reviewed holding changed',
      () async {
    await place(OrderSide.buy, '1');
    await execution.place(symbol: 'ITC', side: OrderSide.buy, input: '2');
    final reviewed = repository.account!.holdings.values.toList();
    await execution.place(symbol: 'ITC', side: OrderSide.sell, input: '1');
    final current = repository.account;

    await expectLater(execution.closeAllPositions(reviewed),
        throwsA(failure('Holdings changed')));
    expect(repository.account, same(current));
    expect(store.writes, 3);
  });

  test('re-buy after a full exit starts with the new fill cost', () async {
    tick(10001);
    await place(OrderSide.buy, '2');
    tick(10010);
    await place(OrderSide.sell, '2');
    expect(repository.account!.holdings, isEmpty);

    tick(12345);
    final reBuy = await place(OrderSide.buy, '3');
    final holding = repository.account!.holdings['TCS']!;
    expect(holding.quantity, 3);
    expect(holding.averagePaise, 12345);
    expect(holding.investedPaise, 37035);
    expect(reBuy.walletPaise, 1462983);
    expect(repository.account!.orders, hasLength(3));
  });

  test('additional buys use accumulated paise before rounding average cost',
      () async {
    for (final price in [101, 102, 101]) {
      tick(price);
      await place(OrderSide.buy, '1');
    }
    final holding = repository.account!.holdings['TCS']!;
    expect(holding.quantity, 3);
    expect(holding.investedPaise, 304);
    expect(holding.averagePaise, 101);
  });

  test(
      'invalid inputs and insufficient wallet or holdings leave everything untouched',
      () async {
    final original = repository.account;
    for (final input in ['', '0', '-1', '0.5', '1000001']) {
      await expectLater(
          place(OrderSide.buy, input), throwsA(isA<OrderFailure>()));
    }
    tick(500001);
    await expectLater(
        place(OrderSide.buy, '3'), throwsA(failure('Insufficient balance')));
    await expectLater(
        place(OrderSide.sell, '1'), throwsA(failure('No shares')));
    expect(repository.account, same(original));
    expect(store.writes, 0);

    tick(500000);
    final buy = await place(OrderSide.buy, '3');
    expect(buy.walletPaise, 0);
    await expectLater(
        place(OrderSide.sell, '4'), throwsA(failure('up to 3 shares')));
    expect(repository.account!.walletPaise, 0);
    expect(repository.account!.orders, [buy.order]);
  });

  test('a failed write leaves prior state and persisted record unchanged',
      () async {
    await place(OrderSide.buy, '1');
    final original = repository.account;
    final saved = store.saved;
    store.failWrites = true;
    await expectLater(
        place(OrderSide.sell, '1'), throwsA(failure('Could not save')));
    expect(repository.account, same(original));
    expect(store.saved, same(saved));
    expect(store.writes, 1);
    store.failWrites = false;
    await place(OrderSide.sell, '1');
    expect(repository.account!.orders, hasLength(2));
  });

  test('repository blocks a second engine while the first commit is in flight',
      () async {
    final original = repository.account;
    final gate = Completer<void>();
    store.writeGate = gate;
    tick(300001);
    final pending = place(OrderSide.buy, '1');
    final competingEngine = OrderExecution(market, repository);
    await expectLater(
      competingEngine.place(symbol: 'TCS', side: OrderSide.buy, input: '1'),
      throwsA(failure('already being processed')),
    );
    expect(repository.account, same(original));
    tick(450000);
    gate.complete();
    final receipt = await pending;
    expect(receipt.order.pricePaise, 300001);
    expect(repository.account!.orders, [receipt.order]);
    expect(store.writes, 1);
  });

  test('Hive reopen restores the whole ledger plus stable order IDs', () async {
    final directory =
        await Directory.systemTemp.createTemp('tradeflow-ledger-');
    Hive.init(directory.path);
    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });

    HiveTradingStore open() =>
        HiveTradingStore(openBox: () => Hive.openBox('ledger_test'));
    final disk = TradingRepository(open());
    await disk.ready;
    tick(254861);
    final diskExecution = OrderExecution(market, disk, now: () => timestamp);
    final buy = await diskExecution.place(
        symbol: 'TCS', side: OrderSide.buy, input: '2');
    tick(254862);
    final add = await diskExecution.place(
        symbol: 'TCS', side: OrderSide.buy, input: '1');
    tick(280139);
    final sell = await diskExecution.place(
        symbol: 'TCS', side: OrderSide.sell, input: '1');
    await Hive.close();

    final restored = TradingRepository(open());
    await restored.ready;
    expect(restored.account!.toMap(), disk.account!.toMap());
    expect(restored.walletPaise, sell.walletPaise);
    expect(restored.availableShares('TCS'), 2);
    expect(restored.account!.orders.map((order) => order.id),
        [sell.order.id, add.order.id, buy.order.id]);
    tick(270000);
    final portfolio = PortfolioController(restored, market);
    final value = portfolio.valuation(portfolio.positions!);
    expect(value.investedPaise, BigInt.from(509723));
    expect(value.marketPaise, BigInt.from(540000));
    expect(value.pnlPaise, BigInt.from(30277));
    final afterRestart = await OrderExecution(market, restored)
        .place(symbol: 'TCS', side: OrderSide.sell, input: '2');
    expect(afterRestart.order.id,
        isNot(isIn([sell.order.id, add.order.id, buy.order.id])));
  });

  test(
      'malformed snapshots fall back as a unit and unreadable storage blocks orders',
      () async {
    store.saved = {
      'version': 1,
      'walletPaise': 900,
      'holdings': ['invalid'],
      'orders': []
    };
    final recovered = TradingRepository(store);
    await recovered.ready;
    expect(recovered.walletPaise, TradingAccount.initialWalletPaise);
    expect(recovered.account!.holdings, isEmpty);
    expect(recovered.account!.orders, isEmpty);

    store.failReads = true;
    final unreadable = TradingRepository(store);
    await unreadable.ready;
    expect(unreadable.loadError, isNotNull);
    expect(unreadable.account, isNull);
    await expectLater(
      OrderExecution(market, unreadable)
          .place(symbol: 'TCS', side: OrderSide.buy, input: '1'),
      throwsA(failure('could not be opened')),
    );
    expect(store.writes, 0);
  });
}
