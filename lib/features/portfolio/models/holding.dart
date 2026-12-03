import '../../../core/trading/order_side.dart';

int remainingCostPaise(int investedPaise, int quantity, int remaining) =>
    ((BigInt.from(investedPaise) * BigInt.from(remaining) +
                BigInt.from(quantity ~/ 2)) ~/
            BigInt.from(quantity))
        .toInt();

class Holding {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.averagePaise,
    required this.investedPaise,
    this.isShort = false,
  });

  final String symbol;
  final int quantity;
  final int averagePaise;
  final int investedPaise;
  final bool isShort;

  static Holding? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final symbol = raw['symbol'];
    final quantity = raw['quantity'];
    final average = raw['averagePaise'];
    final invested = raw['investedPaise'];
    final short = raw['isShort'];
    if (symbol is! String ||
        symbol.isEmpty ||
        quantity is! int ||
        quantity <= 0 ||
        quantity > maxExactTradingInteger ||
        average is! int ||
        average <= 0 ||
        average > maxExactTradingInteger ||
        invested is! int ||
        invested < quantity ||
        invested > maxExactTradingInteger ||
        (short != null && short is! bool)) {
      return null;
    }
    return Holding(
        symbol: symbol,
        quantity: quantity,
        averagePaise: average,
        investedPaise: invested,
        isShort: short == true);
  }

  Map<String, Object?> toMap() => {
        'symbol': symbol,
        'quantity': quantity,
        'averagePaise': averagePaise,
        'investedPaise': investedPaise,
        if (isShort) 'isShort': true,
      };
}
