class Stock {
  const Stock(this.symbol, this.companyName, this.referencePaise);

  final String symbol;
  final String companyName;
  final int referencePaise;

  double get referenceInr => referencePaise / 100;
}
