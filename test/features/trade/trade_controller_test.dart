import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/market/controllers/market_controller.dart';
import 'package:trading_app/core/market/models/price_tick.dart';
import 'package:trading_app/core/market/services/mock_market_feed.dart';
import 'package:trading_app/core/trading/order_side.dart';
import 'package:trading_app/core/trading/trading_repository.dart';
import 'package:trading_app/features/trade/controllers/trade_controller.dart';
import 'package:trading_app/features/trade/services/order_execution.dart';

import '../../support/memory_trading_store.dart';

void main() {
  test('ticket reads committed holdings for only the selected symbol',
      () async {
    final market = MarketController(feed: MockMarketFeed());
    final repository = TradingRepository(MemoryTradingStore());
    await repository.ready;
    final execution = OrderExecution(market, repository);
    await execution.place(symbol: 'TCS', side: OrderSide.buy, input: '3');
    final controller = TradeController(
      quote: market.requireQuote('TCS'),
      repository: repository,
      execution: execution,
    );
    controller.selectSide(OrderSide.sell);
    controller.setQuantity('3');
    expect(controller.estimate!.availableShares, 3);
    expect(controller.estimate!.canSubmit, isTrue);
    controller.setQuantity('4');
    expect(controller.estimate!.canSubmit, isFalse);
    expect(await controller.submit(), isNull);
    expect(controller.executionError, contains('up to 3'));
    expect(repository.availableShares('TCS'), 3);
    expect(repository.account!.orders, hasLength(1));
  });

  test('ticket revalidates fresh price and blocks another submit while saving',
      () async {
    final market = MarketController(feed: MockMarketFeed());
    final store = MemoryTradingStore();
    final repository = TradingRepository(store);
    await repository.ready;
    final controller = TradeController(
      quote: market.requireQuote('TCS'),
      repository: repository,
      execution: OrderExecution(market, repository),
    );
    controller.setQuantity('2');
    expect(controller.estimate!.canSubmit, isTrue);

    market.applyTick(const PriceTick(symbol: 'TCS', ltpPaise: 800000));
    expect(await controller.submit(), isNull);
    expect(controller.executionError, contains('Insufficient balance'));
    expect(store.writes, 0);

    market.applyTick(const PriceTick(symbol: 'TCS', ltpPaise: 450000));
    final gate = Completer<void>();
    store.writeGate = gate;
    final pending = controller.submit();
    expect(controller.submitting, isTrue);
    expect(await controller.submit(), isNull);
    gate.complete();
    expect((await pending)!.walletPaise, 600000);
    expect(controller.submitting, isFalse);
    expect(repository.account!.orders, hasLength(1));
    expect(store.writes, 1);
  });
}
