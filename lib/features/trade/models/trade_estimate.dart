import '../../../core/market/market_price_format.dart';
import '../../../core/trading/order_side.dart';
import '../../portfolio/models/holding.dart';

export '../../../core/trading/order_side.dart' show OrderSide;

typedef TradeQuantity = ({int? value, String? error});

class TradeEstimate {
  const TradeEstimate._({
    required this.side,
    required this.ltpPaise,
    required this.balancePaise,
    required this.availableShares,
    required this.quantity,
    required this.quantityError,
    required this.orderValuePaise,
    required this.orderError,
    required this.coverBalancePaise,
  });

  static const maxQuantity = 1000000;
  static final _whole = RegExp(r'^[0-9]+$');

  static TradeQuantity parseQuantity(String input) {
    final text = input.trim();
    if (text.isEmpty) return (value: null, error: 'Enter a quantity.');
    if (!_whole.hasMatch(text)) {
      return (value: null, error: 'Enter a positive whole number.');
    }
    if (text.length > 7) {
      return (value: null, error: 'Quantity must be 1,000,000 or fewer.');
    }
    final value = int.parse(text);
    if (value > maxQuantity) {
      return (value: null, error: 'Quantity must be 1,000,000 or fewer.');
    }
    if (value == 0) {
      return (value: null, error: 'Enter a positive whole number.');
    }
    return (value: value, error: null);
  }

  factory TradeEstimate.calculate({
    required String input,
    required OrderSide side,
    required int ltpPaise,
    required int balancePaise,
    required int availableShares,
    Holding? shortPosition,
  }) =>
      TradeEstimate._evaluate(
        quantity: parseQuantity(input),
        side: side,
        ltpPaise: ltpPaise,
        balancePaise: balancePaise,
        availableShares: availableShares,
        shortPosition: shortPosition,
      );

  /// Prices an entire persisted holding, which can span several orders.
  factory TradeEstimate.forClosing({
    required int ltpPaise,
    required int balancePaise,
    required int availableShares,
    Holding? shortPosition,
  }) =>
      TradeEstimate._evaluate(
        quantity:
            availableShares > 0 && availableShares <= maxExactTradingInteger
                ? (value: availableShares, error: null)
                : (value: null, error: 'This position cannot be closed.'),
        side: shortPosition == null ? OrderSide.sell : OrderSide.cover,
        ltpPaise: ltpPaise,
        balancePaise: balancePaise,
        availableShares: availableShares,
        shortPosition: shortPosition,
      );

  factory TradeEstimate._evaluate({
    required TradeQuantity quantity,
    required OrderSide side,
    required int ltpPaise,
    required int balancePaise,
    required int availableShares,
    required Holding? shortPosition,
  }) {
    final shares = quantity.value;
    int? total;
    int? coverBalance;
    String? orderError;
    if (shares != null) {
      if (ltpPaise <= 0) {
        orderError = 'A price is unavailable for this stock.';
      } else if (ltpPaise > maxExactTradingInteger ~/ shares) {
        orderError = 'Order value is too large. Reduce the quantity.';
      } else {
        total = shares * ltpPaise;
        if (side == OrderSide.buy && shortPosition != null) {
          orderError =
              'Cover the open short in Portfolio before buying this stock.';
        } else if (side == OrderSide.short) {
          orderError = 'Opening short positions is unavailable.';
        } else if (side == OrderSide.buy && total > balancePaise) {
          orderError = 'Insufficient balance. You need '
              '${MarketPriceFormat.inr(total)} but have '
              '${MarketPriceFormat.inr(balancePaise)} available.';
        } else if (side == OrderSide.sell &&
            (shortPosition != null || shares > availableShares)) {
          orderError = availableShares == 0 || shortPosition != null
              ? 'No shares are available to sell.'
              : 'You can sell up to $availableShares shares.';
        } else if (side == OrderSide.cover) {
          if (shortPosition == null) {
            orderError = 'There is no short position to cover.';
          } else if (shares > shortPosition.quantity) {
            orderError =
                'You can cover up to ${shortPosition.quantity} shares.';
          } else {
            final basis = shortPosition.investedPaise -
                remainingCostPaise(shortPosition.investedPaise,
                    shortPosition.quantity, shortPosition.quantity - shares);
            // Release the reserved margin and locked sale proceeds, then pay for the cover.
            final wallet = BigInt.from(balancePaise) +
                (BigInt.from(basis) << 1) -
                BigInt.from(total);
            if (wallet < BigInt.zero) {
              orderError = 'Insufficient funds to cover at this price.';
            } else if (wallet > BigInt.from(maxExactTradingInteger)) {
              orderError = 'Closing this short would exceed the wallet limit.';
            } else {
              coverBalance = wallet.toInt();
            }
          }
        }
      }
    }
    return TradeEstimate._(
      side: side,
      ltpPaise: ltpPaise,
      balancePaise: balancePaise,
      availableShares: switch (side) {
        OrderSide.cover => shortPosition?.quantity ?? 0,
        OrderSide.sell when shortPosition != null => 0,
        _ => availableShares,
      },
      quantity: shares,
      quantityError: quantity.error,
      orderValuePaise: total,
      orderError: orderError,
      coverBalancePaise: coverBalance,
    );
  }

  final OrderSide side;
  final int ltpPaise;
  final int balancePaise;
  final int availableShares;
  final int? quantity;
  final String? quantityError;
  final int? orderValuePaise;
  final String? orderError;
  final int? coverBalancePaise;

  bool get canSubmit => orderValuePaise != null && orderError == null;

  int? get remainingBalancePaise => !canSubmit
      ? null
      : switch (side) {
          OrderSide.buy => balancePaise - orderValuePaise!,
          OrderSide.cover => coverBalancePaise,
          OrderSide.sell || OrderSide.short => null,
        };
}
