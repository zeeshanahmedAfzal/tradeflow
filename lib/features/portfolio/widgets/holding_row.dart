import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/trade_route.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../controllers/portfolio_controller.dart';
import '../models/portfolio_valuation.dart';
import 'close_position_dialog.dart';
import 'portfolio_format.dart';

class HoldingRow extends StatelessWidget {
  const HoldingRow({super.key, required this.position});

  final PortfolioPosition position;

  @override
  Widget build(BuildContext context) {
    final holding = position.holding;
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppLayout.space8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(position.symbol, style: AppTextStyles.sectionTitle),
            Text('${holding.isShort ? 'Short ' : ''}Qty ${holding.quantity}',
                style: AppTextStyles.label),
          ],
        ),
        Text(position.quote?.stock.companyName ?? 'Quote unavailable',
            style: _label),
      ],
    );

    Widget metrics() => _HoldingMetrics(details, position.valuation);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => TradeRoute.open(position.symbol),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppLayout.space16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                position.quote == null ? metrics() : Obx(metrics),
                const SizedBox(height: AppLayout.space8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.loss,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => showClosePosition(holding),
                  child: Text(holding.isShort ? 'Cover short' : 'Close'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HoldingMetrics extends StatelessWidget {
  const _HoldingMetrics(this.details, this.value);

  final Widget details;
  final HoldingValuation value;

  @override
  Widget build(BuildContext context) {
    final pnl = value.pnlPaise;
    final movement = AppTextStyles.profitLoss(pnl?.sign ?? 0);
    final ltp = value.ltpPaise;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: details),
            const SizedBox(width: AppLayout.space8),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(portfolioMoney(pnl, signed: true),
                      style: movement.copyWith(fontSize: 14),
                      textAlign: TextAlign.end),
                  Text(portfolioPercent(value.pnlBasisPoints, signed: true),
                      style: movement.copyWith(fontSize: 12),
                      textAlign: TextAlign.end),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppLayout.space8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                child: _Price(
                    value.holding.isShort
                        ? 'Avg. short price'
                        : 'Avg. buy price',
                    BigInt.from(value.holding.averagePaise))),
            const SizedBox(width: AppLayout.space8),
            Expanded(
                child: _Price('LTP', ltp == null ? null : BigInt.from(ltp),
                    alignEnd: true)),
          ],
        ),
        const SizedBox(height: AppLayout.space8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                child: _Price(
                    value.holding.isShort
                        ? 'Reserved margin'
                        : 'Invested amount',
                    value.investedPaise)),
            const SizedBox(width: AppLayout.space8),
            Expanded(
                child: _Price(
                    value.holding.isShort ? 'Position value' : 'Market value',
                    value.marketPaise,
                    alignEnd: true)),
          ],
        ),
      ],
    );
  }
}

const _label = TextStyle(color: AppColors.secondaryText, fontSize: 12);

class _Price extends StatelessWidget {
  const _Price(this.label, this.value, {this.alignEnd = false});

  final String label;
  final BigInt? value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final align = alignEnd ? TextAlign.end : TextAlign.start;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: _label, textAlign: align),
        Text(
          portfolioMoney(value),
          style: AppTextStyles.financial.copyWith(fontSize: 12),
          textAlign: align,
        ),
      ],
    );
  }
}
