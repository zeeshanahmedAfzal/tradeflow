import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/features/trade/models/trade_estimate.dart';

void main() {
  TradeEstimate estimate(
    String input, {
    OrderSide side = OrderSide.buy,
    int ltp = 294860,
    int balance = 1500000,
    int held = 0,
  }) =>
      TradeEstimate.calculate(
        input: input,
        side: side,
        ltpPaise: ltp,
        balancePaise: balance,
        availableShares: held,
      );

  for (final input in [
    '',
    '0',
    '-1',
    '1.5',
    '2e3',
    'NaN',
    '1000001',
    '9999999999999999999999999'
  ]) {
    test('rejects invalid quantity "$input"', () {
      final result = estimate(input);
      expect(result.quantityError, isNotNull);
      expect(result.orderValuePaise, isNull);
      expect(result.canSubmit, isFalse);
    });
  }

  test('computes exact paise totals and remaining balance for a valid buy', () {
    final result = estimate('3');
    expect(result.quantity, 3);
    expect(result.orderValuePaise, 884580);
    expect(result.remainingBalancePaise, 615420);
    expect(result.canSubmit, isTrue);
    expect(estimate('3', ltp: 101).orderValuePaise, 303);
  });

  test('allows an exact wallet match and blocks an unfunded buy', () {
    final exact = estimate('1', balance: 294860);
    expect(exact.canSubmit, isTrue);
    expect(exact.remainingBalancePaise, 0);
    final unfunded = estimate('10');
    expect(unfunded.orderValuePaise, 2948600);
    expect(unfunded.remainingBalancePaise, isNull);
    expect(unfunded.orderError, contains('Insufficient balance'));
    expect(unfunded.canSubmit, isFalse);
  });

  test('sell validation uses available shares and does not apply buy funds',
      () {
    expect(
        estimate('1', side: OrderSide.sell).orderError, contains('No shares'));
    expect(estimate('3', side: OrderSide.sell, held: 2).canSubmit, isFalse);
    final sell = estimate('2', side: OrderSide.sell, held: 2, balance: 0);
    expect(sell.canSubmit, isTrue);
    expect(sell.orderValuePaise, 589720);
    expect(sell.remainingBalancePaise, isNull);
  });

  test('rejects a total which cannot be represented exactly on web', () {
    final result = estimate('2', ltp: 9007199254740991);
    expect(result.orderValuePaise, isNull);
    expect(result.orderError, isNotNull);
    expect(result.canSubmit, isFalse);
  });
}
