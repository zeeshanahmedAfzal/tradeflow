import '../../../core/trading/order_side.dart';
import '../../portfolio/models/holding.dart';
import 'executed_order.dart';

/// Replays fills in execution order so older purchases inform later sales.
BigInt? realizedPnl(
  List<ExecutedOrder> newestFirst,
  bool Function(ExecutedOrder) includes,
) {
  final open = <String, ({int quantity, int cost})>{};
  var total = BigInt.zero;
  for (final order in newestFirst.reversed) {
    final previous = open[order.symbol];
    if (order.side == OrderSide.buy || order.side == OrderSide.short) {
      open[order.symbol] = (
        quantity: (previous?.quantity ?? 0) + order.quantity,
        cost: (previous?.cost ?? 0) + order.totalPaise,
      );
      continue;
    }

    final included = includes(order);
    if (previous == null || previous.quantity < order.quantity) {
      // Incomplete history cannot establish cost for this sale.
      if (included) return null;
      open.remove(order.symbol);
      continue;
    }
    final remaining = previous.quantity - order.quantity;
    final cost =
        remainingCostPaise(previous.cost, previous.quantity, remaining);
    if (included) {
      final difference = BigInt.from(order.totalPaise - (previous.cost - cost));
      total += order.side == OrderSide.cover ? -difference : difference;
    }
    if (remaining == 0) {
      open.remove(order.symbol);
    } else {
      open[order.symbol] = (quantity: remaining, cost: cost);
    }
  }
  return total;
}
