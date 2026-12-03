import 'package:flutter/material.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../../../core/market/market_price_format.dart';
import '../../../core/trading/order_side.dart';
import '../models/executed_order.dart';

class OrderSideBadge extends StatelessWidget {
  const OrderSideBadge(this.side, {super.key});
  final OrderSide side;

  @override
  Widget build(BuildContext context) {
    final buy = !side.isSale;
    return DecoratedBox(
      decoration: BoxDecoration(
        color:
            buy ? AppColors.softAccent : AppColors.loss.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(AppLayout.radius12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppLayout.space8, vertical: 4),
        child: Text(
          side.name.toUpperCase(),
          style: AppTextStyles.label.copyWith(
            color: buy ? AppColors.brand : AppColors.loss,
          ),
        ),
      ),
    );
  }
}

class OrderDetails extends StatelessWidget {
  const OrderDetails({
    super.key,
    required this.order,
    this.walletPaise,
    this.compact = false,
  });

  final ExecutedOrder order;
  final int? walletPaise;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final local = order.executedAt.toLocal();
    final localizations = MaterialLocalizations.of(context);
    final time = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final timestamp =
        '${localizations.formatMediumDate(local)}, ${local.year} · $time';
    final price = MarketPriceFormat.inr(order.pricePaise);
    final total = MarketPriceFormat.inr(order.totalPaise);
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _LedgerValue('Qty', '${order.quantity}')),
              const SizedBox(width: AppLayout.space8),
              Expanded(flex: 2, child: _LedgerValue('Price', price)),
              const SizedBox(width: AppLayout.space8),
              Expanded(
                  flex: 2,
                  child: _LedgerValue('Total', total, rightAligned: true)),
            ],
          ),
          const SizedBox(height: AppLayout.space8),
          Text(timestamp,
              style: const TextStyle(
                  color: AppColors.secondaryText, fontSize: 11)),
        ],
      );
    }
    return Column(
      children: [
        _Detail('Quantity', '${order.quantity}', financial: true),
        _Detail('Executed price', price, financial: true),
        _Detail('Total executed value', total, financial: true),
        _Detail(
          'Execution time',
          timestamp,
        ),
        if (walletPaise case final wallet?)
          _Detail('Updated wallet balance', MarketPriceFormat.inr(wallet),
              financial: true),
      ],
    );
  }
}

class _LedgerValue extends StatelessWidget {
  const _LedgerValue(this.label, this.value, {this.rightAligned = false});

  final String label;
  final String value;
  final bool rightAligned;

  @override
  Widget build(BuildContext context) {
    final align = rightAligned ? TextAlign.end : TextAlign.start;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label,
            textAlign: align,
            style:
                const TextStyle(color: AppColors.secondaryText, fontSize: 11)),
        Text(value,
            textAlign: align,
            style: AppTextStyles.financial.copyWith(fontSize: 13)),
      ],
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.label, this.value, {this.financial = false});
  final String label;
  final String value;
  final bool financial;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label,
                style: const TextStyle(
                    color: AppColors.secondaryText, fontSize: 12)),
          ),
          const SizedBox(width: AppLayout.space8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: financial
                  ? AppTextStyles.financial.copyWith(fontSize: 13)
                  : const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
