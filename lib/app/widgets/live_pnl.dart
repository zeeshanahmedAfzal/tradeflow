import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_layout.dart';
import '../../core/market/controllers/market_controller.dart';
import '../../core/trading/trading_repository.dart';
import '../../features/portfolio/models/portfolio_valuation.dart';
import '../../features/portfolio/widgets/portfolio_format.dart';
import '../theme/app_text_styles.dart';

class LivePnl extends StatelessWidget {
  const LivePnl({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = Get.find<TradingRepository>();
    final market = Get.find<MarketController>();
    return Obx(() {
      final holdings = repository.account?.holdings;
      if (holdings == null) return const _PnlBadge(null);
      if (holdings.isEmpty) return _PnlBadge(BigInt.zero);

      final positions = [
        for (final holding in holdings.values)
          (holding: holding, quote: market.quoteFor(holding.symbol)),
      ];
      if (positions.any((position) => position.quote == null)) {
        return const _PnlBadge(null);
      }
      return Obx(
        () {
          final valuation = PortfolioValuation(positions.map((position) =>
              HoldingValuation(
                  position.holding, position.quote!.price.ltpPaise)));
          return _PnlBadge(valuation.pnlPaise);
        },
        key: ValueKey(holdings.keys.join(',')),
      );
    });
  }
}

class _PnlBadge extends StatelessWidget {
  const _PnlBadge(this.paise);

  final BigInt? paise;

  @override
  Widget build(BuildContext context) {
    final amount = portfolioMoney(paise, signed: true);
    return Tooltip(
      message: 'Live unrealized portfolio P&L: $amount',
      child: Container(
        constraints: const BoxConstraints(maxWidth: 140),
        padding: const EdgeInsets.symmetric(horizontal: AppLayout.space8),
        alignment: Alignment.centerRight,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('Live P&L',
                  style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
              Text(amount,
                  style: AppTextStyles.profitLoss(paise?.sign ?? 0)
                      .copyWith(fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}
