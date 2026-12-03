import 'package:get/get.dart';

import '../../core/market/controllers/market_controller.dart';
import '../../core/market/services/mock_market_feed.dart';

class MarketBinding extends Bindings {
  static const _stressEnabled = bool.fromEnvironment('TRADEFLOW_MARKET_STRESS');
  MarketController? _ownedMarket;

  @override
  void dependencies() {
    if (Get.isRegistered<MarketController>()) return;

    _ownedMarket = Get.put<MarketController>(
      MarketController(
        feed: MockMarketFeed(
          config: _stressEnabled
              ? MarketFeedConfig.stress
              : MarketFeedConfig.normal,
        ),
      ),
      permanent: true,
    );
  }

  void dispose() {
    final market = _ownedMarket;
    _ownedMarket = null;
    if (market != null &&
        Get.isRegistered<MarketController>() &&
        identical(Get.find<MarketController>(), market)) {
      Get.delete<MarketController>(force: true);
    }
  }
}
