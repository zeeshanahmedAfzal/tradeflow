import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/trade_route.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../../../core/market/controllers/market_controller.dart';
import '../../../core/widgets/app_surface.dart';
import '../../markets/widgets/stock_row.dart';
import '../controllers/watchlist_controller.dart';
import '../models/watchlist_config.dart';
import '../widgets/stock_picker.dart';
import '../widgets/watchlist_dialogs.dart';
import '../widgets/watchlist_selector.dart';

class WatchlistView extends GetView<WatchlistController> {
  const WatchlistView({super.key});

  Future<void> _addStocks(Watchlist list, MarketController market) async {
    final watchlists = controller;
    final symbols = await Get.bottomSheet<List<String>>(
      StockPicker(watchlist: list, market: market),
      isScrollControlled: true,
    );
    if (symbols != null && !watchlists.isClosed) {
      watchlists.addStocks(list.id, symbols);
    }
  }

  @override
  Widget build(BuildContext context) {
    final market = Get.find<MarketController>();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Obx(() {
          final list = controller.active;
          if (list == null) {
            return const Center(child: Text('Loading watchlists…'));
          }
          final error = controller.storageError;
          return ReorderableListView.builder(
            key: ValueKey(list.id),
            padding: const EdgeInsets.all(AppLayout.space16),
            buildDefaultDragHandles: false,
            itemCount: list.symbols.length,
            onReorder: (from, to) => controller.reorder(list.id, from, to),
            proxyDecorator: (child, _, __) => Material(
              type: MaterialType.transparency,
              child: child,
            ),
            header: _WatchlistHeader(
              list: list,
              lists: controller.lists,
              storageError: error,
              onSelect: controller.select,
              onManage: () => manageWatchlists(controller),
              onCreate: () => editWatchlistName(controller),
              onAdd: () => _addStocks(list, market),
            ),
            itemBuilder: (context, index) {
              final symbol = list.symbols[index];
              return _WatchlistRow(
                key: ValueKey(symbol),
                position: index,
                first: index == 0,
                last: index == list.symbols.length - 1,
                quote: market.requireQuote(symbol),
                onRemove: () => controller.removeStock(list.id, symbol),
              );
            },
          );
        }),
      ),
    );
  }
}

class _WatchlistHeader extends StatelessWidget {
  const _WatchlistHeader({
    required this.list,
    required this.lists,
    required this.storageError,
    required this.onSelect,
    required this.onManage,
    required this.onCreate,
    required this.onAdd,
  });

  final Watchlist list;
  final List<Watchlist> lists;
  final String? storageError;
  final ValueChanged<String> onSelect;
  final VoidCallback onManage;
  final VoidCallback onCreate;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final selector =
        WatchlistSelector(selected: list, options: lists, onSelect: onSelect);
    final addStocks = FilledButton.icon(
      onPressed: onAdd,
      icon: const Icon(Icons.add, size: 18),
      label: const Text('Add stocks'),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: 6.0),
                  child: Text('Watchlist', style: AppTextStyles.pageTitle),
                )),
            const SizedBox(width: AppLayout.space8),
            Tooltip(
              message: 'New watchlist',
              child: ElevatedButton(
                onPressed: onCreate,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brand,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  minimumSize: const Size(0, 35),
                  maximumSize: const Size(124, double.infinity),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                child: const Text(
                  'Create New',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Manage watchlists',
              onPressed: onManage,
              iconSize: 26,
              style: IconButton.styleFrom(
                minimumSize: const Size(40, 48),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: EdgeInsets.zero,
                alignment: AlignmentDirectional.centerEnd,
              ),
              icon: const Icon(Icons.more_vert),
            ),
          ],
        ),
        const SizedBox(height: AppLayout.space8),
        selector,
        if (storageError case final error?)
          Padding(
            padding: const EdgeInsets.only(top: AppLayout.space8),
            child: Text(error, style: const TextStyle(color: AppColors.loss)),
          ),
        const SizedBox(height: AppLayout.space8),
        if (list.symbols.isEmpty)
          _EmptyWatchlist(action: addStocks)
        else ...[
          Padding(
            padding: const EdgeInsets.only(bottom: AppLayout.space8),
            child: Row(
              children: [
                const Expanded(
                    child: Text('Stocks', style: AppTextStyles.sectionTitle)),
                TextButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add stocks'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _EmptyWatchlist extends StatelessWidget {
  const _EmptyWatchlist({required this.action});

  final Widget action;

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      padding: const EdgeInsets.all(AppLayout.space24),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.softAccent,
            foregroundColor: AppColors.brand,
            child: Icon(Icons.bookmark_border, size: 22),
          ),
          const SizedBox(height: AppLayout.space16),
          const Text(
            'Your watchlist is empty',
            style: AppTextStyles.sectionTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppLayout.space8),
          const Text(
            'Save the stocks you want to follow.',
            style: TextStyle(color: AppColors.secondaryText),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppLayout.space16),
          action,
        ],
      ),
    );
  }
}

class _WatchlistRow extends StatelessWidget {
  const _WatchlistRow({
    super.key,
    required this.position,
    required this.first,
    required this.last,
    required this.quote,
    required this.onRemove,
  });

  final int position;
  final bool first;
  final bool last;
  final StockQuote quote;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(AppLayout.radius12);
    const border = BorderSide(color: AppColors.border);
    final symbol = quote.stock.symbol;
    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        top: first ? radius : Radius.zero,
        bottom: last ? radius : Radius.zero,
      ),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border(
            top: first ? border : BorderSide.none,
            left: border,
            right: border,
            bottom: border,
          ),
        ),
        child: Material(
          color: AppColors.surface,
          child: Row(
            children: [
              ReorderableDragStartListener(
                index: position,
                child: Tooltip(
                  message: 'Reorder $symbol',
                  child: const SizedBox(
                    width: 32,
                    height: 48,
                    child: Icon(Icons.drag_indicator,
                        size: 17, color: AppColors.neutralData),
                  ),
                ),
              ),
              Expanded(
                child: StockRow(
                  quote: quote,
                  compact: true,
                  onTap: () => TradeRoute.open(symbol),
                ),
              ),
              IconButton(
                tooltip: 'Remove $symbol',
                onPressed: onRemove,
                icon: const Icon(Icons.close,
                    size: 16, color: AppColors.secondaryText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
