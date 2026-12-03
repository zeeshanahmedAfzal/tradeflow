import 'package:get/get.dart';

import '../../../core/trading/order_side.dart';
import '../../../core/trading/trading_repository.dart';
import '../models/executed_order.dart';
import '../models/realized_pnl.dart';

enum OrderFilter { all, buy, sell }

typedef OrderPeriod = ({DateTime start, DateTime end});

class OrdersController extends GetxController {
  OrdersController(this.repository);

  final TradingRepository repository;
  final _filter = OrderFilter.all.obs;
  final _customPeriod = Rxn<OrderPeriod>();

  OrderFilter get filter => _filter.value;
  void select(OrderFilter filter) => _filter.value = filter;

  OrderPeriod? get customPeriod => _customPeriod.value;
  void selectPeriod(OrderPeriod? period) => _customPeriod.value = period;

  DateTime firstSelectableDate(DateTime fallback) {
    var first = fallback;
    for (final order in repository.account?.orders ?? const <ExecutedOrder>[]) {
      final local = order.executedAt.toLocal();
      if (local.isBefore(first)) first = local;
    }
    return first;
  }

  bool Function(ExecutedOrder) _periodPredicate() {
    final now = DateTime.now();
    final period = customPeriod ?? (start: now, end: now);
    final start =
        DateTime(period.start.year, period.start.month, period.start.day);
    final end = DateTime(period.end.year, period.end.month, period.end.day + 1);
    return (order) =>
        !order.executedAt.isBefore(start) && order.executedAt.isBefore(end);
  }

  BigInt? get periodPnl {
    final account = repository.account;
    return account == null
        ? null
        : realizedPnl(account.orders, _periodPredicate());
  }

  List<ExecutedOrder> get visibleOrders {
    final orders = repository.account?.orders ?? const <ExecutedOrder>[];
    final includes = _periodPredicate();
    final side = switch (filter) {
      OrderFilter.all => null,
      OrderFilter.buy => OrderSide.buy,
      OrderFilter.sell => OrderSide.sell,
    };
    return orders
        .where((order) =>
            includes(order) &&
            (side == null || order.side.isSale == side.isSale))
        .toList();
  }
}
