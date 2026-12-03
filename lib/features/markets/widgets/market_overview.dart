import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../../../core/market/market_price_format.dart';
import '../../../core/trading/trading_repository.dart';
import '../../../core/widgets/financial_panel.dart';

class PortfolioSnapshot extends StatelessWidget {
  const PortfolioSnapshot({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = Get.find<TradingRepository>();
    return FinancialPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Expanded(
                  child: Text('Available wallet balance',
                      style: AppTextStyles.metricLabel)),
              Icon(Icons.account_balance_wallet_outlined,
                  size: 19, color: AppColors.pineMuted),
            ],
          ),
          const SizedBox(height: AppLayout.space8),
          Obx(() {
            final balance = repository.walletPaise;
            if (balance == null) {
              return Text(repository.loadError ?? 'Loading wallet…',
                  style: AppTextStyles.metricLabel);
            }
            return Text(
              MarketPriceFormat.inr(balance),
              style: AppTextStyles.featuredAmount,
            );
          }),
          const SizedBox(height: AppLayout.space8),
          const Text('Simulated funds', style: AppTextStyles.metricLabel),
        ],
      ),
    );
  }
}
