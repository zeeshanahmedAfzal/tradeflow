import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

abstract final class TradeRoute {
  static const path = '/trade';
  static const confirmation = '/trade-confirmation';

  static void open(String symbol) {
    FocusManager.instance.primaryFocus?.unfocus();
    Get.toNamed<void>(path, arguments: symbol);
  }
}
