import '../../../core/trading/order_side.dart';

enum OrderStatus { executed }

class ExecutedOrder {
  const ExecutedOrder({
    required this.id,
    required this.symbol,
    required this.companyName,
    required this.side,
    required this.quantity,
    required this.pricePaise,
    required this.totalPaise,
    required this.executedAt,
  });

  final String id;
  final String symbol;
  final String companyName;
  final OrderSide side;
  final int quantity;
  final int pricePaise;
  final int totalPaise;
  final DateTime executedAt;
  OrderStatus get status => OrderStatus.executed;

  static ExecutedOrder? fromMap(Object? raw) {
    if (raw is! Map || raw['status'] != OrderStatus.executed.name) return null;
    final id = raw['id'];
    final symbol = raw['symbol'];
    final company = raw['companyName'];
    final quantity = raw['quantity'];
    final price = raw['pricePaise'];
    final total = raw['totalPaise'];
    final timestamp = raw['executedAt'];
    final time = timestamp is String ? DateTime.tryParse(timestamp) : null;
    final side = switch (raw['side']) {
      'buy' => OrderSide.buy,
      'sell' => OrderSide.sell,
      'short' => OrderSide.short,
      'cover' => OrderSide.cover,
      _ => null,
    };
    if (id is! String ||
        id.isEmpty ||
        symbol is! String ||
        symbol.isEmpty ||
        company is! String ||
        company.isEmpty ||
        side == null ||
        time == null ||
        quantity is! int ||
        quantity <= 0 ||
        price is! int ||
        price <= 0 ||
        quantity > maxExactTradingInteger ~/ price ||
        total is! int ||
        total != price * quantity) {
      return null;
    }
    return ExecutedOrder(
        id: id,
        symbol: symbol,
        companyName: company,
        side: side,
        quantity: quantity,
        pricePaise: price,
        totalPaise: total,
        executedAt: time.toUtc());
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'symbol': symbol,
        'companyName': companyName,
        'side': side.name,
        'quantity': quantity,
        'pricePaise': pricePaise,
        'totalPaise': totalPaise,
        'status': status.name,
        'executedAt': executedAt.toUtc().toIso8601String(),
      };
}
