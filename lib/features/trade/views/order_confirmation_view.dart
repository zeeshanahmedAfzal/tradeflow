import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/shell/shell_controller.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/widgets/live_pnl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../../../core/trading/trading_account.dart';
import '../../../core/widgets/app_surface.dart';
import '../../../core/widgets/financial_panel.dart';
import '../../orders/widgets/order_details.dart';

class OrderConfirmationView extends StatelessWidget {
  const OrderConfirmationView({super.key});

  void _finish({required bool viewOrders}) {
    if (Get.isRegistered<ShellController>()) {
      final shell = Get.find<ShellController>();
      if (viewOrders) {
        shell.showOrders();
      } else {
        shell.showMarkets();
      }
    }
    Get.until((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final receipt = Get.arguments;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order confirmation'),
        actions: const [LivePnl()],
      ),
      body: receipt is! OrderReceipt
          ? const Center(child: Text('Order confirmation is unavailable.'))
          : SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: ListView(
                    padding: const EdgeInsets.all(AppLayout.space16),
                    children: [
                      FinancialPanel(
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle_outline,
                                color: AppColors.pineGain, size: 24),
                            const SizedBox(width: AppLayout.space8),
                            Expanded(
                              child: Text(
                                'Order executed',
                                style: AppTextStyles.routeTitle
                                    .copyWith(color: AppColors.surface),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppLayout.space16),
                      AppSurface(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: AppLayout.space8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(receipt.order.symbol,
                                    style: AppTextStyles.sectionTitle),
                                OrderSideBadge(receipt.order.side),
                              ],
                            ),
                            Text(receipt.order.companyName),
                            const Divider(height: AppLayout.space24),
                            OrderDetails(
                                order: receipt.order,
                                walletPaise: receipt.walletPaise),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppLayout.space16),
                      FilledButton(
                        onPressed: () => _finish(viewOrders: true),
                        child: const Text('View Orders'),
                      ),
                      const SizedBox(height: AppLayout.space8),
                      OutlinedButton(
                        onPressed: () => _finish(viewOrders: false),
                        child: const Text('Back to Markets'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
