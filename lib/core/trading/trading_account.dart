import '../../features/orders/models/executed_order.dart';
import '../../features/portfolio/models/holding.dart';
import 'order_side.dart';

class TradingAccount {
  TradingAccount({
    required this.walletPaise,
    required Map<String, Holding> holdings,
    required Iterable<ExecutedOrder> orders,
  })  : holdings = Map.unmodifiable(holdings),
        orders = List.unmodifiable(orders);

  static const initialWalletPaise = 1500000;
  factory TradingAccount.initial() =>
      TradingAccount(walletPaise: initialWalletPaise, holdings: {}, orders: []);

  final int walletPaise;
  final Map<String, Holding> holdings;
  final List<ExecutedOrder> orders;

  static TradingAccount? fromMap(Object? raw) {
    if (raw is! Map || raw['version'] != 1) return null;
    final wallet = raw['walletPaise'];
    final savedHoldings = raw['holdings'];
    final savedOrders = raw['orders'];
    if (wallet is! int ||
        wallet < 0 ||
        wallet > maxExactTradingInteger ||
        savedHoldings is! List ||
        savedOrders is! List) {
      return null;
    }

    final holdings = <String, Holding>{};
    for (final saved in savedHoldings) {
      final holding = Holding.fromMap(saved);
      if (holding == null || holdings.containsKey(holding.symbol)) return null;
      holdings[holding.symbol] = holding;
    }
    final orders = <ExecutedOrder>[];
    final ids = <String>{};
    for (final saved in savedOrders) {
      final order = ExecutedOrder.fromMap(saved);
      if (order == null || !ids.add(order.id)) return null;
      orders.add(order);
    }
    return TradingAccount(
        walletPaise: wallet, holdings: holdings, orders: orders);
  }

  Map<String, Object?> toMap() => {
        'version': 1,
        'walletPaise': walletPaise,
        'holdings': [for (final holding in holdings.values) holding.toMap()],
        'orders': [for (final order in orders) order.toMap()],
      };
}

class OrderReceipt {
  const OrderReceipt(this.order, this.walletPaise);
  final ExecutedOrder order;
  final int walletPaise;
}

class OrderFailure implements Exception {
  const OrderFailure(this.message);
  final String message;
}
