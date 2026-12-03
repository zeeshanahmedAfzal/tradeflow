import '../../../core/market/controllers/market_controller.dart';
import '../../../core/trading/order_side.dart';
import '../../../core/trading/trading_account.dart';
import '../../../core/trading/trading_repository.dart';
import '../../orders/models/executed_order.dart';
import '../../portfolio/models/holding.dart';
import '../models/trade_estimate.dart';

class OrderExecution {
  OrderExecution(this._market, this._repository, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final MarketController _market;
  final TradingRepository _repository;
  final DateTime Function() _now;

  Future<OrderReceipt> place({
    required String symbol,
    required OrderSide side,
    required String input,
  }) =>
      _place(symbol: symbol, side: side, input: input);

  Future<OrderReceipt> closePosition(Holding reviewed) => _place(
        symbol: reviewed.symbol,
        side: reviewed.isShort ? OrderSide.cover : OrderSide.sell,
        reviewed: reviewed,
      );

  Future<void> closeAllPositions(List<Holding> reviewed) async {
    await _repository.transact((account) {
      if (account.holdings.isEmpty) {
        throw const OrderFailure('There are no open positions to close.');
      }
      if (reviewed.length != account.holdings.length ||
          reviewed.any((holding) =>
              !identical(account.holdings[holding.symbol], holding))) {
        throw const OrderFailure(
            'Holdings changed. Cancel and reopen Close all positions.');
      }

      // Build all fills synchronously, then persist one account snapshot.
      var updated = account;
      for (final holding in reviewed) {
        updated = _fill(updated,
            symbol: holding.symbol,
            side: holding.isShort ? OrderSide.cover : OrderSide.sell,
            reviewed: holding);
      }
      return updated;
    });
  }

  Future<OrderReceipt> _place({
    required String symbol,
    required OrderSide side,
    String? input,
    Holding? reviewed,
  }) =>
      _repository.transact((account) => _fill(account,
          symbol: symbol, side: side, input: input, reviewed: reviewed));

  TradingAccount _fill(
    TradingAccount account, {
    required String symbol,
    required OrderSide side,
    String? input,
    Holding? reviewed,
  }) {
    final holding = account.holdings[symbol];
    if (reviewed != null) {
      if (holding == null) {
        throw const OrderFailure('This position is already closed.');
      }
      // A new holding can have the same quantity after an exit and re-buy.
      if (!identical(holding, reviewed)) {
        throw const OrderFailure(
            'This position changed. Reopen Close Position to review it.');
      }
    }
    final quote = _market.quoteFor(symbol);
    if (quote == null) {
      throw const OrderFailure('This stock is unavailable.');
    }
    final price = quote.price.ltpPaise;
    final estimate = reviewed == null
        ? TradeEstimate.calculate(
            input: input!,
            side: side,
            ltpPaise: price,
            balancePaise: account.walletPaise,
            availableShares: holding?.quantity ?? 0,
            shortPosition: holding?.isShort == true ? holding : null,
          )
        : TradeEstimate.forClosing(
            ltpPaise: price,
            balancePaise: account.walletPaise,
            availableShares: holding!.quantity,
            shortPosition: holding.isShort ? holding : null,
          );
    if (!estimate.canSubmit) {
      throw OrderFailure(estimate.quantityError ??
          estimate.orderError ??
          'This order could not be placed.');
    }
    final quantity = estimate.quantity!;
    final total = estimate.orderValuePaise!;
    final holdings = Map<String, Holding>.of(account.holdings);
    final int wallet;
    if (side == OrderSide.buy) {
      wallet = account.walletPaise - total;
      holdings[symbol] = _buy(symbol, holding, quantity, price, total);
    } else {
      if (side == OrderSide.cover) {
        wallet = estimate.coverBalancePaise!;
      } else if (total > maxExactTradingInteger - account.walletPaise) {
        throw const OrderFailure('This sale would exceed the wallet limit.');
      } else {
        wallet = account.walletPaise + total;
      }
      final remaining = holding!.quantity - quantity;
      if (remaining == 0) {
        holdings.remove(symbol);
      } else {
        holdings[symbol] = Holding(
          symbol: symbol,
          quantity: remaining,
          averagePaise: holding.averagePaise,
          isShort: holding.isShort,
          investedPaise: remainingCostPaise(
              holding.investedPaise, holding.quantity, remaining),
        );
      }
    }

    final ids = account.orders.map((order) => order.id).toSet();
    var sequence = account.orders.length + 1;
    while (ids.contains('TF-$sequence')) {
      sequence++;
    }
    final order = ExecutedOrder(
      id: 'TF-$sequence',
      symbol: symbol,
      companyName: quote.stock.companyName,
      side: side,
      quantity: quantity,
      pricePaise: price,
      totalPaise: total,
      executedAt: _now().toUtc(),
    );
    return TradingAccount(
      walletPaise: wallet,
      holdings: holdings,
      orders: [order, ...account.orders],
    );
  }

  Holding _buy(
      String symbol, Holding? holding, int quantity, int price, int total) {
    if (holding == null) {
      return Holding(
          symbol: symbol,
          quantity: quantity,
          averagePaise: price,
          investedPaise: total);
    }
    if (total > maxExactTradingInteger - holding.investedPaise ||
        quantity > maxExactTradingInteger - holding.quantity) {
      throw const OrderFailure('This order would exceed the holding limit.');
    }
    final combined = holding.quantity + quantity;
    final invested = holding.investedPaise + total;
    return Holding(
      symbol: symbol,
      quantity: combined,
      averagePaise: _roundHalfUp(
        BigInt.from(invested),
        combined,
      ),
      investedPaise: invested,
    );
  }

  // BigInt keeps intermediate products exact even on Flutter web.
  static int _roundHalfUp(BigInt numerator, int denominator) =>
      ((numerator + BigInt.from(denominator ~/ 2)) ~/ BigInt.from(denominator))
          .toInt();
}
