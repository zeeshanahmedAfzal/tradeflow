import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/trade_route.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/widgets/live_pnl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../../../core/market/models/stock.dart';
import '../../../core/widgets/app_surface.dart';
import '../controllers/trade_controller.dart';
import '../models/trade_estimate.dart';
import '../widgets/order_summary.dart';
import '../widgets/quantity_control.dart';
import '../widgets/trade_quote.dart';

class TradeView extends GetView<TradeController> {
  const TradeView({super.key});

  @override
  Widget build(BuildContext context) {
    final ticket = controller;
    final quote = ticket.quote;
    if (quote == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Trade ticket'),
          actions: const [LivePnl()],
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(AppLayout.space16),
            child: Text(
              'Stock unavailable. Go back and select a stock from Markets or Watchlist.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final scaffold = Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        title: _StockTitle(stock: quote.stock),
        actions: const [LivePnl()],
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(AppLayout.space16),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                TradeQuote(quote: quote),
                const SizedBox(height: AppLayout.space16),
                _SideSelector(ticket: ticket),
                const SizedBox(height: AppLayout.space16),
                QuantityControl(ticket: ticket),
                const SizedBox(height: AppLayout.space16),
                Obx(() {
                  final estimate = ticket.estimate;
                  return estimate == null
                      ? AppSurface(
                          child: Text(
                              ticket.loadError ?? 'Loading trading account…'))
                      : OrderSummary(estimate: estimate);
                }),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _SubmitBar(ticket: ticket),
    );
    return Obx(() => PopScope(canPop: !ticket.submitting, child: scaffold));
  }
}

class _StockTitle extends StatelessWidget {
  const _StockTitle({required this.stock});

  final Stock stock;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                stock.symbol,
                style: AppTextStyles.sectionTitle,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppLayout.space8),
            const TradeBadge('NSE'),
          ],
        ),
        Text(
          stock.companyName,
          style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _SideSelector extends StatelessWidget {
  const _SideSelector({required this.ticket});

  final TradeController ticket;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final side = ticket.side;
      return SegmentedButton<OrderSide>(
        segments: const [
          ButtonSegment(value: OrderSide.buy, label: Text('BUY')),
          ButtonSegment(value: OrderSide.sell, label: Text('SELL')),
        ],
        selected: {side},
        showSelectedIcon: false,
        onSelectionChanged: (selection) => ticket.selectSide(selection.single),
        style: ButtonStyle(
          padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: AppLayout.space8 / 2)),
          side:
              const WidgetStatePropertyAll(BorderSide(color: AppColors.border)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? (side.isSale ? AppColors.loss : AppColors.brand)
                : AppColors.surface,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.surface
                : AppColors.primaryText,
          ),
        ),
      );
    });
  }
}

class _SubmitBar extends StatelessWidget {
  const _SubmitBar({required this.ticket});

  final TradeController ticket;

  Future<void> _submit(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final receipt = await ticket.submit();
    if (receipt != null &&
        context.mounted &&
        ModalRoute.of(context)?.isCurrent == true) {
      Get.offNamed<void>(TradeRoute.confirmation, arguments: receipt);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.all(AppLayout.space16),
        child: Align(
          alignment: Alignment.center,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 568),
            child: Obx(() {
              final submitting = ticket.submitting;
              final error = ticket.executionError;
              final enabled = ticket.estimate?.canSubmit == true && !submitting;
              final side = ticket.side;
              final action = 'Place ${side.label} Order';
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppLayout.space8),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(error,
                            style: const TextStyle(color: AppColors.loss)),
                      ),
                    ),
                  FilledButton(
                    style: side.isSale
                        ? FilledButton.styleFrom(
                            backgroundColor: AppColors.loss,
                            foregroundColor: AppColors.surface,
                            disabledBackgroundColor:
                                AppColors.loss.withValues(alpha: .10),
                            disabledForegroundColor: AppColors.loss,
                          )
                        : null,
                    onPressed: enabled ? () => _submit(context) : null,
                    child: Text(submitting ? 'Placing order…' : action),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}
