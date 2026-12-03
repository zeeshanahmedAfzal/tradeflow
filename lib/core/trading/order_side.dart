enum OrderSide {
  buy,
  sell,
  short,
  cover;

  bool get isSale => this == sell || this == short;
  String get label => switch (this) {
        buy => 'Buy',
        sell => 'Sell',
        short => 'Short',
        cover => 'Cover',
      };
}

/// Highest integer represented exactly by every TradeFlow target.
const maxExactTradingInteger = 9007199254740991;
