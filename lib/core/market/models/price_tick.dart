/// A simulated last traded price for one symbol.
class PriceTick {
  const PriceTick({required this.symbol, required this.ltpPaise});

  final String symbol;
  final int ltpPaise;
}
