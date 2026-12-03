/// An immutable quote snapshot. Monetary amounts are stored in integer paise.
class StockPrice {
  StockPrice({
    required this.referencePaise,
    required this.ltpPaise,
    required this.previousPaise,
    required Iterable<int> historyPaise,
  }) : historyPaise = List.unmodifiable(historyPaise);

  final int referencePaise;
  final int ltpPaise;
  final int previousPaise;
  final List<int> historyPaise;

  double get ltpInr => ltpPaise / 100;
  int get changePaise => ltpPaise - referencePaise;
  double get changeInr => changePaise / 100;
  double get changePercent => changePaise / referencePaise * 100;
}
