import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../../../core/market/controllers/market_controller.dart';
import '../../../core/market/market_price_format.dart';
import '../models/watchlist_config.dart';

class StockPicker extends StatefulWidget {
  const StockPicker({super.key, required this.watchlist, required this.market});

  final Watchlist watchlist;
  final MarketController market;

  @override
  State<StockPicker> createState() => _StockPickerState();
}

class _StockPickerState extends State<StockPicker> {
  final _query = ''.obs;
  final _selected = <String>{}.obs;

  @override
  void dispose() {
    _query.close();
    _selected.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Get.bottomSheet already reserves space for the keyboard.
    return FractionallySizedBox(
      heightFactor: .94,
      child: Material(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppLayout.radius16)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text('Add stocks', style: AppTextStyles.pageTitle),
                    ),
                    IconButton(
                      tooltip: 'Close stock picker',
                      onPressed: () => Get.back<void>(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppLayout.space16),
                child: TextField(
                  decoration: const InputDecoration(
                    labelText: 'Search by symbol or company',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) =>
                      _query.value = value.trim().toLowerCase(),
                ),
              ),
              Expanded(child: Obx(_results)),
              Padding(
                padding: const EdgeInsets.all(AppLayout.space16),
                child: SizedBox(
                  width: double.infinity,
                  child: Obx(() {
                    final count = _selected.length;
                    return FilledButton(
                      onPressed: count == 0
                          ? null
                          : () => Get.back(result: _selected.toList()),
                      child: Text(count == 0
                          ? 'Add Selected'
                          : 'Add Selected ($count)'),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _results() {
    final query = _query.value;
    final matches = widget.market.stocks
        .where((stock) =>
            stock.symbol.toLowerCase().contains(query) ||
            stock.companyName.toLowerCase().contains(query))
        .toList(growable: false);
    if (matches.isEmpty) return const Center(child: Text('No matching stocks'));

    return ListView.separated(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: matches.length,
      separatorBuilder: (context, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final symbol = matches[index].symbol;
        final quote = widget.market.requireQuote(symbol);
        final added = widget.watchlist.symbols.contains(symbol);
        return Obx(() {
          final selected = _selected.contains(symbol);
          return _PickerRow(
            key: ValueKey(symbol),
            quote: quote,
            added: added,
            selected: selected,
            onChanged: (value) {
              if (value == true) {
                _selected.add(symbol);
              } else {
                _selected.remove(symbol);
              }
            },
          );
        });
      },
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    super.key,
    required this.quote,
    required this.added,
    required this.selected,
    required this.onChanged,
  });

  final StockQuote quote;
  final bool added;
  final bool selected;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    final stock = quote.stock;
    return InkWell(
      onTap: added ? null : () => onChanged(!selected),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppLayout.space8),
        child: Row(
          children: [
            Checkbox(
              value: added || selected,
              onChanged: added ? null : onChanged,
              semanticLabel:
                  added ? '${stock.symbol}, already added' : stock.symbol,
            ),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(stock.symbol, style: AppTextStyles.label),
                  Text(
                    stock.companyName,
                    style: const TextStyle(
                        color: AppColors.secondaryText, fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppLayout.space8),
            Expanded(
              flex: 2,
              child: Obx(() {
                final price = quote.price;
                final change = price.changePercent;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      MarketPriceFormat.inr(price.ltpPaise),
                      style: AppTextStyles.financial.copyWith(fontSize: 14),
                      textAlign: TextAlign.end,
                    ),
                    Text(
                      '${change > 0 ? '+' : ''}${change.toStringAsFixed(2)}%',
                      style: AppTextStyles.profitLoss(change)
                          .copyWith(fontSize: 11),
                    ),
                    if (added)
                      const Text('Added',
                          style:
                              TextStyle(color: AppColors.brand, fontSize: 11)),
                  ],
                );
              }),
            ),
            const SizedBox(width: AppLayout.space8),
          ],
        ),
      ),
    );
  }
}
