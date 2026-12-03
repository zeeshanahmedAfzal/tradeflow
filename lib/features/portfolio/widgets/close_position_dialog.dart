import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../../../core/market/controllers/market_controller.dart';
import '../../../core/market/market_price_format.dart';
import '../../../core/trading/trading_account.dart';
import '../../../core/trading/trading_repository.dart';
import '../../trade/models/trade_estimate.dart';
import '../../trade/services/order_execution.dart';
import '../models/holding.dart';

void showClosePosition(Holding holding) {
  final market = Get.find<MarketController>();
  final repository = Get.find<TradingRepository>();
  Get.dialog<void>(
    _ClosePositionDialog(
      reviewed: holding,
      quote: market.quoteFor(holding.symbol),
      repository: repository,
      execution: OrderExecution(market, repository),
    ),
    barrierDismissible: false,
  );
}

class _ClosePositionDialog extends StatefulWidget {
  const _ClosePositionDialog({
    required this.reviewed,
    required this.quote,
    required this.repository,
    required this.execution,
  });

  final Holding reviewed;
  final StockQuote? quote;
  final TradingRepository repository;
  final OrderExecution execution;

  @override
  State<_ClosePositionDialog> createState() => _ClosePositionDialogState();
}

class _ClosePositionDialogState extends State<_ClosePositionDialog> {
  final _saving = false.obs;
  final _error = RxnString();
  final _receipt = Rxn<OrderReceipt>();

  @override
  void dispose() {
    _saving.close();
    _error.close();
    _receipt.close();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_saving.value || _receipt.value != null) return;
    _saving.value = true;
    _error.value = null;
    try {
      final receipt = await widget.execution.closePosition(widget.reviewed);
      if (mounted) _receipt.value = receipt;
    } on OrderFailure catch (failure) {
      if (mounted) _error.value = failure.message;
    } finally {
      if (mounted) _saving.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final receipt = _receipt.value;
      if (receipt != null) return _ClosedPosition(receipt: receipt);

      final saving = _saving.value;
      final reviewed = widget.reviewed;
      final account = widget.repository.account;
      final current = account?.holdings[reviewed.symbol];
      final quote = widget.quote;
      final ltp = quote?.price.ltpPaise;
      final estimate = ltp == null || account == null
          ? null
          : TradeEstimate.forClosing(
              ltpPaise: ltp,
              balancePaise: account.walletPaise,
              availableShares: reviewed.quantity,
              shortPosition: reviewed.isShort ? reviewed : null,
            );
      final validation = account == null
          ? 'Trading data is unavailable.'
          : current == null
              ? 'This position is already closed.'
              : !identical(current, reviewed)
                  ? 'This position changed. Reopen Close Position to review it.'
                  : ltp == null
                      ? 'A live price is unavailable for this stock.'
                      : estimate?.quantityError ?? estimate?.orderError;
      final error = validation ?? _error.value;

      return PopScope(
        canPop: !saving,
        child: AlertDialog(
          scrollable: true,
          title: const Text('Close Position'),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(reviewed.symbol, style: AppTextStyles.sectionTitle),
              if (quote != null) Text(quote.stock.companyName),
              const SizedBox(height: AppLayout.space8),
              Text(
                reviewed.isShort
                    ? 'This buys back every share in this short at the market price.'
                    : 'This sells every share in this position at the market price.',
              ),
              const SizedBox(height: AppLayout.space16),
              _Detail('Quantity', reviewed.quantity.toString()),
              _Detail('Current LTP', _money(ltp)),
              _Detail(
                  reviewed.isShort
                      ? 'Estimated buyback cost'
                      : 'Estimated proceeds',
                  _money(estimate?.orderValuePaise)),
              if (error != null) ...[
                const SizedBox(height: AppLayout.space8),
                Semantics(
                  liveRegion: true,
                  child: Text(error,
                      style: const TextStyle(color: AppColors.loss)),
                ),
              ],
            ],
          ),
          actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(padding: _actionPadding),
                    onPressed: saving ? null : () => Get.back<void>(),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: AppLayout.space8),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      padding: _actionPadding,
                      backgroundColor: AppColors.loss,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: !saving &&
                            validation == null &&
                            estimate?.canSubmit == true
                        ? _confirm
                        : null,
                    child: Text(
                        saving
                            ? 'Closing…'
                            : (reviewed.isShort
                                ? 'Confirm Cover'
                                : 'Confirm Sell'),
                        textAlign: TextAlign.center),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

const _actionPadding = EdgeInsets.all(AppLayout.space8);

class _ClosedPosition extends StatelessWidget {
  const _ClosedPosition({required this.receipt});

  final OrderReceipt receipt;

  @override
  Widget build(BuildContext context) {
    final order = receipt.order;
    return AlertDialog(
      scrollable: true,
      icon: const Icon(Icons.check_circle_outline, color: AppColors.profit),
      title: const Text('Position Closed'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(order.symbol, style: AppTextStyles.sectionTitle),
          Text(order.companyName),
          const SizedBox(height: AppLayout.space16),
          _Detail('Executed quantity', order.quantity.toString()),
          _Detail('Execution price', _money(order.pricePaise)),
          _Detail(
              order.side == OrderSide.cover ? 'Buyback cost' : 'Sale proceeds',
              _money(order.totalPaise)),
          _Detail('Wallet balance', _money(receipt.walletPaise)),
        ],
      ),
      actions: [
        FilledButton(
            onPressed: () => Get.back<void>(), child: const Text('Done')),
      ],
    );
  }
}

String _money(int? paise) => paise == null ? '—' : MarketPriceFormat.inr(paise);

class _Detail extends StatelessWidget {
  const _Detail(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppLayout.space8),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: AppLayout.space8),
          Expanded(
            child: Text(value,
                textAlign: TextAlign.end,
                style: AppTextStyles.financial.copyWith(fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
