import 'package:get/get.dart';

import '../../../core/market/controllers/market_controller.dart';
import '../../../core/trading/trading_repository.dart';
import '../controllers/trade_controller.dart';
import '../services/order_execution.dart';

class TradeBinding extends Bindings {
  @override
  void dependencies() {
    final argument = Get.arguments;
    final market = Get.find<MarketController>();
    final quote = argument is String
        ? market.quoteFor(argument.trim().toUpperCase())
        : null;
    Get.lazyPut<TradeController>(() {
      final repository = Get.find<TradingRepository>();
      return TradeController(
        quote: quote,
        repository: repository,
        execution: OrderExecution(market, repository),
      );
    });
  }
}
