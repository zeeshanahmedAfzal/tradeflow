import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_layout.dart';
import '../../../core/market/controllers/market_controller.dart';
import '../../../core/trading/trading_account.dart';
import '../../../core/trading/trading_repository.dart';
import '../../trade/services/order_execution.dart';
import '../models/holding.dart';

void showCloseAllPositions(List<Holding> holdings) {
  Get.dialog<void>(
    _CloseAllPositionsDialog(
      holdings: holdings,
      execution: OrderExecution(
          Get.find<MarketController>(), Get.find<TradingRepository>()),
    ),
    barrierDismissible: false,
  );
}

class _CloseAllPositionsDialog extends StatefulWidget {
  const _CloseAllPositionsDialog(
      {required this.holdings, required this.execution});

  final List<Holding> holdings;
  final OrderExecution execution;

  @override
  State<_CloseAllPositionsDialog> createState() =>
      _CloseAllPositionsDialogState();
}

class _CloseAllPositionsDialogState extends State<_CloseAllPositionsDialog> {
  bool _saving = false;
  bool _closed = false;
  String? _error;

  Future<void> _confirm() async {
    if (_saving || _closed) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.execution.closeAllPositions(widget.holdings);
      if (mounted) setState(() => _closed = true);
    } on OrderFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.holdings.length;
    final positions = '$count ${count == 1 ? 'position' : 'positions'}';
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        scrollable: true,
        title: Text(_closed ? 'All positions closed' : 'Close all positions?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_closed
                ? 'Closed $positions. View the fills in Orders.'
                : 'Close $positions at current prices? This sells owned shares and buys back any shorts.'),
            if (_error != null) ...[
              const SizedBox(height: AppLayout.space8),
              Semantics(
                liveRegion: true,
                child: Text(_error!,
                    style: const TextStyle(color: AppColors.loss)),
              ),
            ],
          ],
        ),
        actions: _closed
            ? [
                FilledButton(
                    onPressed: Get.back<void>, child: const Text('Done'))
              ]
            : [
                OutlinedButton(
                  onPressed: _saving ? null : () => Get.back<void>(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.loss,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _saving ? null : _confirm,
                  child: Text(_saving ? 'Closing…' : 'Close all positions'),
                ),
              ],
      ),
    );
  }
}
