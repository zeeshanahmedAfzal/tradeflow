import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../../../core/market/controllers/market_controller.dart';
import '../../../core/market/market_price_format.dart';
import 'price_flash.dart';

class StockRow extends StatelessWidget {
  const StockRow({
    super.key,
    required this.quote,
    required this.onTap,
    this.compact = false,
  });

  final StockQuote quote;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          quote.stock.symbol,
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          quote.stock.companyName,
          style: const TextStyle(color: AppColors.secondaryText, fontSize: 11),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
    return Obx(() {
      final price = quote.price;
      final movement = AppTextStyles.profitLoss(price.changePaise);
      final lastPrice = Text(
        MarketPriceFormat.inr(price.ltpPaise),
        style: compact
            ? AppTextStyles.financial.copyWith(fontSize: 14)
            : const TextStyle(fontSize: 14),
        textAlign: TextAlign.end,
      );
      final financials = Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (compact)
            lastPrice
          else
            PriceFlash(
              ltpPaise: price.ltpPaise,
              previousPaise: price.previousPaise,
              child: lastPrice,
            ),
          Text(
            MarketPriceFormat.change(price.changePaise, price.changePercent),
            style: movement.copyWith(fontSize: 11),
            textAlign: TextAlign.end,
          ),
        ],
      );

      return Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: compact ? 68 : 56),
            child: Padding(
              padding: compact
                  ? const EdgeInsets.symmetric(vertical: AppLayout.space8)
                  : const EdgeInsets.all(AppLayout.space8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final scale = MediaQuery.textScalerOf(context).scale(14);
                  if (constraints.maxWidth < (compact ? 200 : 240) ||
                      scale > 20) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        identity,
                        const SizedBox(height: AppLayout.space8),
                        financials,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: identity),
                      const SizedBox(width: AppLayout.space8),
                      SizedBox(
                        width: constraints.maxWidth * (compact ? .46 : .42),
                        child: financials,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
    });
  }
}
