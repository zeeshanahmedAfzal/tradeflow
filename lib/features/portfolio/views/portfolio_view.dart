import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/shell/shell_controller.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../../../core/widgets/app_surface.dart';
import '../controllers/portfolio_controller.dart';
import '../widgets/close_all_positions_dialog.dart';
import '../widgets/holding_row.dart';
import '../widgets/portfolio_overview.dart';

class PortfolioView extends GetView<PortfolioController> {
  const PortfolioView({super.key});

  @override
  Widget build(BuildContext context) {
    final portfolio = controller;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Obx(() {
          final positions = portfolio.positions;
          if (positions == null) {
            return Center(
                child: Text(portfolio.loadError ?? 'Loading portfolio…'));
          }
          final hasLiveQuotes =
              positions.any((position) => position.quote != null);
          final symbols = _symbolKey(positions);
          Widget overview() =>
              PortfolioOverview(value: portfolio.valuation(positions));

          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // _PortfolioTitle(count: positions.length),
                      const SizedBox(height: AppLayout.space8),
                      if (hasLiveQuotes)
                        Obx(overview, key: symbols)
                      else
                        overview(),
                      const SizedBox(height: 4),
                      _HoldingsHeader(
                        portfolio: portfolio,
                        onCloseAll: positions.isEmpty
                            ? null
                            : () => showCloseAllPositions([
                                  for (final position in positions)
                                    position.holding,
                                ]),
                      ),
                      if (positions.isEmpty) ...[
                        const SizedBox(height: AppLayout.space8),
                        const _EmptyPortfolio(),
                      ],
                    ],
                  ),
                ),
              ),
              if (positions.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  sliver:
                      _HoldingsList(portfolio: portfolio, positions: positions),
                ),
            ],
          );
        }),
      ),
    );
  }
}

ValueKey<String> _symbolKey(List<PortfolioPosition> positions) => ValueKey(
    'portfolio-quotes:${positions.map((position) => position.symbol).join(',')}');

// class _PortfolioTitle extends StatelessWidget {
//   const _PortfolioTitle({required this.count});
//
//   final int count;
//
//   @override
//   Widget build(BuildContext context) {
//     return Wrap(
//       alignment: WrapAlignment.spaceBetween,
//       crossAxisAlignment: WrapCrossAlignment.center,
//       spacing: AppLayout.space8,
//       runSpacing: AppLayout.space8,
//       children: [
//         const Text('Portfolio', style: AppTextStyles.pageTitle),
//         DecoratedBox(
//           decoration: BoxDecoration(
//             color: AppColors.softAccent,
//             borderRadius: BorderRadius.circular(AppLayout.radius12),
//           ),
//           child: Padding(
//             padding: const EdgeInsets.symmetric(
//                 horizontal: AppLayout.space8, vertical: 4),
//             child: Text(
//               '$count ${count == 1 ? 'holding' : 'holdings'}',
//               style: AppTextStyles.label.copyWith(color: AppColors.brand),
//             ),
//           ),
//         ),
//       ],
//     );
//   }
// }

class _HoldingsHeader extends StatelessWidget {
  const _HoldingsHeader({required this.portfolio, required this.onCloseAll});

  final PortfolioController portfolio;
  final VoidCallback? onCloseAll;

  static const _sortLabels = {
    PortfolioSort.pnl: 'P&L (₹)',
    PortfolioSort.value: 'Current Value',
    PortfolioSort.symbol: 'Symbol',
  };

  @override
  Widget build(BuildContext context) {
    const title = Text('Holdings', style: AppTextStyles.sectionTitle);
    final closeAll = onCloseAll;
    if (closeAll == null) return title;

    return AppSurface(
      borderRadius: 5,
      padding: const EdgeInsetsDirectional.only(start: AppLayout.space16),
      child: Row(
        children: [
          const Expanded(child: title),
          const SizedBox(width: AppLayout.space8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 144),
            child: Obx(() {
              final selected = portfolio.sort;
              return MenuAnchor(
                alignmentOffset: const Offset(0, 4),
                style: const MenuStyle(
                  alignment: AlignmentDirectional.bottomEnd,
                  minimumSize: WidgetStatePropertyAll(Size(152, 0)),
                ),
                menuChildren: [
                  for (final option in _sortLabels.entries)
                    MenuItemButton(
                      onPressed: () => portfolio.selectSort(option.key),
                      trailingIcon: option.key == selected
                          ? const Icon(Icons.check, size: 16)
                          : null,
                      child: Text(option.value),
                    ),
                  MenuItemButton(
                    onPressed: closeAll,
                    child: const Text('Close all position'),
                  ),
                ],
                builder: (context, menu, child) => Semantics(
                  label: 'Sort holdings',
                  child: OutlinedButton(
                    key: const ValueKey('holdings-sort'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppLayout.space8),
                      // backgroundColor: AppC,
                      foregroundColor: AppColors.brand,
                      side: BorderSide.none,
                    ),
                    onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                            child: Text(_sortLabels[selected]!,
                                style: AppTextStyles.label)),
                        const SizedBox(width: AppLayout.space8),
                        const Icon(Icons.keyboard_arrow_down, size: 18),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
          SizedBox(width: 10)
          // PopupMenuButton<bool>(
          //   tooltip: 'Holdings actions',
          //   icon: const Icon(Icons.more_vert, color: AppColors.secondaryText),
          //   position: PopupMenuPosition.under,
          //   onSelected: (_) => closeAll(),
          //   itemBuilder: (context) => const [
          //     PopupMenuItem(
          //       value: true,
          //       child: Text('Close all positions',
          //           style: TextStyle(color: AppColors.loss)),
          //     ),
          //   ],
          // ),
        ],
      ),
    );
  }
}

class _HoldingsList extends StatefulWidget {
  const _HoldingsList({required this.portfolio, required this.positions});

  final PortfolioController portfolio;
  final List<PortfolioPosition> positions;

  @override
  State<_HoldingsList> createState() => _HoldingsListState();
}

class _HoldingsListState extends State<_HoldingsList> {
  Map<String, HoldingRow> _rows = {};
  List<String>? _lastOrder;
  Widget? _lastSliver;

  @override
  void initState() {
    super.initState();
    _refreshRows();
  }

  @override
  void didUpdateWidget(covariant _HoldingsList oldWidget) {
    super.didUpdateWidget(oldWidget);
    _refreshRows();
  }

  void _refreshRows() {
    final next = <String, HoldingRow>{};
    for (final position in widget.positions) {
      final existing = _rows[position.symbol];
      next[position.symbol] = existing != null &&
              identical(existing.position.holding, position.holding) &&
              identical(existing.position.quote, position.quote)
          ? existing
          : HoldingRow(key: ValueKey(position.symbol), position: position);
    }
    if (!mapEquals(_rows, next)) {
      _rows = next;
      _lastSliver = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final ordered = widget.portfolio.sortedPositions(widget.positions);
      final symbols = [for (final entry in ordered) entry.symbol];
      // A tick can change rank data without changing the rendered order.
      if (_lastSliver != null && listEquals(symbols, _lastOrder)) {
        return _lastSliver!;
      }

      final rows = [for (final symbol in symbols) _rows[symbol]!];
      final indices = {
        for (var index = 0; index < rows.length; index++) rows[index].key: index
      };
      _lastOrder = symbols;
      return _lastSliver = DecoratedSliver(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.all(Radius.circular(AppLayout.radius16)),
        ),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => rows[index],
            childCount: rows.length,
            findChildIndexCallback: (key) => indices[key],
          ),
        ),
      );
    }, key: _symbolKey(widget.positions));
  }
}

class _EmptyPortfolio extends StatelessWidget {
  const _EmptyPortfolio();

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      child: Column(
        children: [
          const CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.softAccent,
            foregroundColor: AppColors.brand,
            child: Icon(Icons.pie_chart_outline),
          ),
          const SizedBox(height: AppLayout.space16),
          const Text(
            'You don’t own any stocks yet',
            style: AppTextStyles.sectionTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppLayout.space8),
          const Text(
            'Buy stocks from Markets or Watchlist to see them here.',
            style: TextStyle(color: AppColors.secondaryText),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppLayout.space16),
          FilledButton(
            onPressed: () => Get.find<ShellController>().showMarkets(),
            child: const Text('Browse Markets'),
          ),
        ],
      ),
    );
  }
}
