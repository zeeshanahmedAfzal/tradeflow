import 'package:get/get.dart';

import '../../../core/market/controllers/market_controller.dart';
import '../../../core/trading/trading_account.dart';
import '../../../core/trading/trading_repository.dart';
import '../models/trade_estimate.dart';
import '../services/order_execution.dart';

class TradeController extends GetxController {
  TradeController({
    required this.quote,
    required TradingRepository repository,
    required OrderExecution execution,
  })  : _repository = repository,
        _execution = execution;

  final StockQuote? quote;
  final TradingRepository _repository;
  final OrderExecution _execution;
  final _side = OrderSide.buy.obs;
  final _input = '1'.obs;
  final _submitting = false.obs;
  final _executionError = RxnString();

  OrderSide get side => _side.value;
  String get input => _input.value;
  bool get submitting => _submitting.value;
  String? get executionError => _executionError.value;
  String? get loadError => _repository.loadError;
  TradeQuantity get quantity => TradeEstimate.parseQuantity(input);

  TradeEstimate? get estimate {
    final selected = quote;
    final account = _repository.account;
    if (selected == null || account == null) return null;
    final holding = account.holdings[selected.stock.symbol];
    return TradeEstimate.calculate(
      input: input,
      side: side,
      ltpPaise: selected.price.ltpPaise,
      balancePaise: account.walletPaise,
      availableShares: holding?.quantity ?? 0,
      shortPosition: holding?.isShort == true ? holding : null,
    );
  }

  void selectSide(OrderSide side) {
    _side.value = side;
    _executionError.value = null;
  }

  void setQuantity(String input) {
    _input.value = input;
    _executionError.value = null;
  }

  Future<OrderReceipt?> submit() async {
    final symbol = quote?.stock.symbol;
    if (isClosed || submitting || symbol == null) return null;
    final orderSide = side;
    final orderInput = input;
    _executionError.value = null;
    _submitting.value = true;
    try {
      return await _execution.place(
          symbol: symbol, side: orderSide, input: orderInput);
    } on OrderFailure catch (failure) {
      if (!isClosed) _executionError.value = failure.message;
      return null;
    } finally {
      if (!isClosed) _submitting.value = false;
    }
  }
}
