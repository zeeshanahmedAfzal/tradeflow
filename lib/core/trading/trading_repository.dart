import 'package:get/get.dart';

import 'trading_account.dart';
import 'trading_store.dart';

class TradingRepository {
  TradingRepository(this._store) {
    ready = _restore();
  }

  final TradingStore _store;
  final _account = Rxn<TradingAccount>();
  final _loadError = RxnString();
  late final Future<void> ready;
  bool _writing = false;

  TradingAccount? get account => _account.value;
  String? get loadError => _loadError.value;
  int? get walletPaise => account?.walletPaise;
  int availableShares(String symbol) {
    final holding = account?.holdings[symbol];
    return holding == null || holding.isShort ? 0 : holding.quantity;
  }

  Future<void> _restore() async {
    try {
      final raw = await _store.read();
      _account.value = TradingAccount.fromMap(raw) ?? TradingAccount.initial();
    } catch (_) {
      _loadError.value =
          'Trading data could not be opened. Restart TradeFlow to try again.';
    }
  }

  Future<OrderReceipt> transact(
      TradingAccount Function(TradingAccount) prepare) async {
    if (_writing) {
      throw const OrderFailure('An order is already being processed.');
    }
    _writing = true;
    try {
      final current = account;
      if (current == null) {
        throw OrderFailure(loadError ??
            'Trading data is still loading. Try again in a moment.');
      }
      final updated = prepare(current);
      final receipt = OrderReceipt(updated.orders.first, updated.walletPaise);
      try {
        // A single Hive put commits the wallet, holdings and history together.
        await _store.write(updated.toMap());
      } catch (_) {
        throw const OrderFailure('Could not save the order. Please try again.');
      }
      _account.value = updated;
      return receipt;
    } finally {
      _writing = false;
    }
  }
}
