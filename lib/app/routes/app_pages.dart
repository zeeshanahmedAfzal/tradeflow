import 'package:get/get.dart';

import '../../features/trade/bindings/trade_binding.dart';
import '../../features/trade/views/order_confirmation_view.dart';
import '../../features/trade/views/trade_view.dart';
import '../bindings/shell_binding.dart';
import '../shell/app_shell.dart';
import 'trade_route.dart';

abstract final class AppPages {
  static const home = '/';

  static final pages = [
    GetPage(name: home, page: AppShell.new, binding: ShellBinding()),
    GetPage(
      name: TradeRoute.path,
      page: TradeView.new,
      binding: TradeBinding(),
    ),
    GetPage(
      name: TradeRoute.confirmation,
      page: OrderConfirmationView.new,
    ),
  ];
}
