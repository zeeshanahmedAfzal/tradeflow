import 'package:get/get.dart';

import '../../core/trading/trading_repository.dart';
import '../../core/trading/trading_store.dart';

class TradingBinding extends Bindings {
  TradingRepository? _owned;

  @override
  void dependencies() {
    if (Get.isRegistered<TradingRepository>()) return;
    final store = Get.isRegistered<TradingStore>()
        ? Get.find<TradingStore>()
        : HiveTradingStore();
    _owned =
        Get.put<TradingRepository>(TradingRepository(store), permanent: true);
  }

  void dispose() {
    if (_owned != null &&
        Get.isRegistered<TradingRepository>() &&
        identical(Get.find<TradingRepository>(), _owned)) {
      Get.delete<TradingRepository>(force: true);
    }
    _owned = null;
  }
}
