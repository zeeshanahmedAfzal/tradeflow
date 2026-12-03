import 'package:flutter/material.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../../../core/widgets/app_surface.dart';
import '../../../core/widgets/financial_panel.dart';
import '../models/portfolio_valuation.dart';
import 'portfolio_format.dart';

class PortfolioOverview extends StatelessWidget {
  const PortfolioOverview({super.key, required this.value});

  final PortfolioValuation value;

  @override
  Widget build(BuildContext context) {
    final pnl = value.pnlPaise;
    final movement = AppTextStyles.profitLoss(pnl?.sign ?? 0, onPine: true);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FinancialPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Current Portfolio Value',
                  style: AppTextStyles.metricLabel),
              const SizedBox(height: 4),
              Text(
                portfolioMoney(value.marketPaise),
                style: AppTextStyles.featuredAmount,
              ),
              const Divider(
                  height: AppLayout.space24, color: AppColors.pineBorder),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Invested',
                            style: AppTextStyles.metricLabel),
                        const SizedBox(height: 4),
                        Text(
                          portfolioMoney(value.investedPaise),
                          style: AppTextStyles.financial
                              .copyWith(color: AppColors.surface),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppLayout.space8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Unrealized P&L',
                            style: AppTextStyles.metricLabel),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: AppLayout.space8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(portfolioMoney(pnl, signed: true),
                                style: movement),
                            Text(
                              portfolioPercent(value.pnlBasisPoints,
                                  signed: true),
                              style: movement.copyWith(fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (value.hasUnpricedHoldings)
                const Padding(
                  padding: EdgeInsets.only(top: AppLayout.space8),
                  child: Text('Some holdings have no live quote.',
                      style: AppTextStyles.metricLabel),
                ),
            ],
          ),
        ),
        if (value.positions.isNotEmpty) ...[
          const SizedBox(height: AppLayout.space16),
          PortfolioAllocation(value: value),
        ],
      ],
    );
  }
}

const _label = TextStyle(fontSize: 12, color: AppColors.secondaryText);

class PortfolioAllocation extends StatefulWidget {
  const PortfolioAllocation({super.key, required this.value});

  final PortfolioValuation value;

  @override
  State<PortfolioAllocation> createState() => _PortfolioAllocationState();
}

class _PortfolioAllocationState extends State<PortfolioAllocation> {
  bool _expanded = false;

  static const _colors = [
    AppColors.brand,
    AppColors.primaryText,
    AppColors.neutralData,
    AppColors.softAccent,
    AppColors.profit,
  ];

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    final entries = [
      for (final (index, position) in value.positions.indexed)
        if (_expanded)
          (
            symbol: position.holding.symbol,
            basisPoints: position.marketPaise == null
                ? null
                : value.allocationOf(position),
            color: _colors[index % _colors.length],
          ),
    ];
    return AppSurface(
      padding: EdgeInsets.zero,
      borderRadius: 5,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: AppLayout.space16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value.hasUnpricedHoldings
                        ? 'Allocation (priced holdings)'
                        : 'Allocation',
                    style: AppTextStyles.sectionTitle,
                  ),
                ),
                IconButton(
                  tooltip: _expanded ? 'Hide allocation' : 'Show allocation',
                  onPressed: () => setState(() => _expanded = !_expanded),
                  color: AppColors.brand,
                  icon: Icon(_expanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down),
                ),
              ],
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (value.allocationValuePaise > BigInt.zero) ...[
                    const SizedBox(height: AppLayout.space8),
                    ExcludeSemantics(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppLayout.radius12),
                        child: SizedBox(
                          height: AppLayout.space8,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final entry in entries)
                                if ((entry.basisPoints?.sign ?? 0) > 0)
                                  Expanded(
                                    flex: entry.basisPoints!.toInt(),
                                    child: ColoredBox(color: entry.color),
                                  ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppLayout.space8),
                  if (value.allocationValuePaise == BigInt.zero)
                    const Text('No priced allocation yet.', style: _label),
                  if (entries.isNotEmpty)
                    Wrap(
                      spacing: AppLayout.space16,
                      runSpacing: AppLayout.space8,
                      children: [
                        for (final entry in entries)
                          Text.rich(
                            TextSpan(
                              children: [
                                WidgetSpan(
                                  alignment: PlaceholderAlignment.middle,
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 4),
                                    child: Icon(Icons.circle,
                                        size: 8, color: entry.color),
                                  ),
                                ),
                                TextSpan(
                                    text:
                                        '${entry.symbol} ${portfolioPercent(entry.basisPoints)}'),
                              ],
                            ),
                            style: AppTextStyles.label,
                          ),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
