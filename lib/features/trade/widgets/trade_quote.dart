import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../../../core/market/controllers/market_controller.dart';
import '../../../core/market/market_price_format.dart';
import '../../../core/widgets/financial_panel.dart';

class TradeQuote extends StatelessWidget {
  const TradeQuote({super.key, required this.quote});

  final StockQuote quote;

  @override
  Widget build(BuildContext context) {
    return FinancialPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppLayout.space8,
            runSpacing: AppLayout.space8,
            children: [
              Text('Live LTP', style: AppTextStyles.metricLabel),
              TradeBadge('MARKET ORDER'),
            ],
          ),
          const SizedBox(height: AppLayout.space8),
          Obx(() {
            final price = quote.price;
            return Wrap(
              spacing: AppLayout.space16,
              runSpacing: AppLayout.space8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  MarketPriceFormat.inr(price.ltpPaise),
                  style: AppTextStyles.featuredAmount,
                ),
                Text(
                  MarketPriceFormat.change(
                      price.changePaise, price.changePercent),
                  style:
                      AppTextStyles.profitLoss(price.changePaise, onPine: true)
                          .copyWith(fontSize: 12),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class TradeBadge extends StatelessWidget {
  const TradeBadge(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.softAccent,
        borderRadius: BorderRadius.circular(AppLayout.radius12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppLayout.space8, vertical: 4),
        child: Text(label,
            style: AppTextStyles.label.copyWith(
              color: AppColors.brand,
              fontSize: 10,
            )),
      ),
    );
  }
}
