import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_layout.dart';
import '../../features/markets/views/markets_view.dart';
import '../../features/orders/views/orders_view.dart';
import '../../features/portfolio/views/portfolio_view.dart';
import '../../features/watchlist/views/watchlist_view.dart';
import '../theme/app_text_styles.dart';
import '../widgets/live_pnl.dart';
import 'shell_controller.dart';

class AppShell extends GetView<ShellController> {
  const AppShell({super.key});

  static const _tabs = [
    (
      view: MarketsView(),
      label: 'Markets',
      icon: Icons.candlestick_chart_outlined,
    ),
    (view: WatchlistView(), label: 'Watchlist', icon: Icons.bookmark_border),
    (view: PortfolioView(), label: 'Portfolio', icon: Icons.pie_chart_outline),
    (view: OrdersView(), label: 'Orders', icon: Icons.receipt_long_outlined),
  ];

  Future<void> _handleBack(BuildContext context, bool didPop) async {
    if (didPop || ModalRoute.of(context)?.isCurrent != true) return;

    if (!controller.isOnMarkets) {
      controller.showMarkets();
      return;
    }

    final exit = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Exit TradeFlow?'),
        content: const Text('Close the application?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
    if (exit == true && context.mounted) await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final scaffold = Obx(() {
      final index = controller.selectedIndex;
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const _ShellHeader(),
              Expanded(
                child: IndexedStack(
                  index: index,
                  children: [
                    for (final (tabIndex, tab) in _tabs.indexed)
                      TickerMode(enabled: tabIndex == index, child: tab.view),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: ColoredBox(
            color: AppColors.surface,
            child: Align(
              alignment: Alignment.center,
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: NavigationBar(
                  selectedIndex: index,
                  onDestinationSelected: controller.selectTab,
                  destinations: [
                    for (final tab in _tabs)
                      NavigationDestination(
                          icon: Icon(tab.icon), label: tab.label),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    });
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) => _handleBack(context, didPop),
      child: scaffold,
    );
  }
}

class _ShellHeader extends StatelessWidget {
  const _ShellHeader();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 8, 0),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.pine,
                  borderRadius:
                      BorderRadius.all(Radius.circular(AppLayout.radius12)),
                ),
                child: SizedBox.square(
                  dimension: 40,
                  child: Icon(Icons.stacked_line_chart_rounded,
                      color: AppColors.pineGain, size: 22),
                ),
              ),
              SizedBox(width: AppLayout.space8),
              Expanded(
                  child: Text('TradeFlow', style: AppTextStyles.pageTitle)),
              SizedBox(width: 112, child: LivePnl()),
            ],
          ),
        ),
      ),
    );
  }
}
