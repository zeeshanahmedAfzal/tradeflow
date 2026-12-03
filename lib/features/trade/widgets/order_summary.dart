import 'package:flutter/material.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../../../core/market/market_price_format.dart';
import '../../../core/widgets/app_surface.dart';
import '../models/trade_estimate.dart';

class OrderSummary extends StatelessWidget {
  const OrderSummary({super.key, required this.estimate});

  final TradeEstimate estimate;

  @override
  Widget build(BuildContext context) {
    final side = estimate.side;
    final total = estimate.orderValuePaise;
    final remaining = estimate.remainingBalancePaise;
    final positionEffect = switch (side) {
      OrderSide.buy => 'Open or add to a long',
      OrderSide.sell => 'Reduce or close the long',
      OrderSide.short => 'Unavailable',
      OrderSide.cover => 'Reduce or close the short',
    };

    return AppSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Order summary', style: AppTextStyles.sectionTitle),
          const SizedBox(height: AppLayout.space8),
          _SummaryLine('Current LTP', MarketPriceFormat.inr(estimate.ltpPaise)),
          _SummaryLine('Quantity', estimate.quantity?.toString() ?? '—'),
          _SummaryLine('Position effect', positionEffect),
          const Divider(height: AppLayout.space16),
          if (side == OrderSide.buy) ...[
            _SummaryLine(
              'Available wallet balance',
              MarketPriceFormat.inr(estimate.balancePaise),
            ),
            _SummaryLine(
              'Estimated remaining balance',
              remaining == null ? '—' : MarketPriceFormat.inr(remaining),
            ),
          ] else ...[
            _SummaryLine(
                side == OrderSide.cover
                    ? 'Available to cover'
                    : 'Available to sell',
                estimate.availableShares == 1
                    ? '1 share'
                    : '${estimate.availableShares} shares'),
            if (side == OrderSide.cover)
              _SummaryLine('Estimated wallet after cover',
                  remaining == null ? '—' : MarketPriceFormat.inr(remaining)),
          ],
          const Divider(height: AppLayout.space16),
          _SummaryLine(
            side == OrderSide.cover
                ? 'Estimated buyback cost'
                : 'Estimated order value',
            total == null ? '—' : MarketPriceFormat.inr(total),
            emphasized: true,
          ),
          if (estimate.orderError case final error?)
            Padding(
              padding: const EdgeInsets.only(top: AppLayout.space8),
              child: Semantics(
                liveRegion: true,
                child:
                    Text(error, style: const TextStyle(color: AppColors.loss)),
              ),
            ),
        ],
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine(this.label, this.value, {this.emphasized = false});

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Text(
              label,
              style: emphasized
                  ? AppTextStyles.label
                  : const TextStyle(
                      color: AppColors.secondaryText, fontSize: 12),
            ),
          ),
          const SizedBox(width: AppLayout.space8),
          Expanded(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTextStyles.financial
                  .copyWith(fontSize: emphasized ? 16 : 13),
            ),
          ),
        ],
      ),
    );
  }
}
