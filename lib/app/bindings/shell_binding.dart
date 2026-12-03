import 'package:get/get.dart';

import '../../core/market/controllers/market_controller.dart';
import '../../core/trading/trading_repository.dart';
import '../../features/orders/controllers/orders_controller.dart';
import '../../features/portfolio/controllers/portfolio_controller.dart';
import '../../features/watchlist/controllers/watchlist_controller.dart';
import '../../features/watchlist/data/watchlist_store.dart';
import '../shell/shell_controller.dart';

class ShellBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(ShellController.new);
    Get.lazyPut(() => OrdersController(Get.find<TradingRepository>()));
    Get.lazyPut(() => PortfolioController(
          Get.find<TradingRepository>(),
          Get.find<MarketController>(),
        ));
    Get.lazyPut<WatchlistStore>(HiveWatchlistStore.new);
    Get.lazyPut<WatchlistController>(() => WatchlistController(
          store: Get.find<WatchlistStore>(),
          validSymbols: Get.find<MarketController>().stocks.map(
                (stock) => stock.symbol,
              ),
        ));
  }
}
