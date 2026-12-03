import 'package:trading_app/core/trading/order_side.dart';
import 'package:trading_app/core/trading/trading_account.dart';
import 'package:trading_app/features/orders/models/executed_order.dart';
import 'package:trading_app/features/portfolio/models/holding.dart';

Map<String, Object?> legacyShortAccount(DateTime time,
    {int quantity = 1, int price = 10000}) {
  final total = quantity * price;
  return TradingAccount(
    walletPaise: TradingAccount.initialWalletPaise - total,
    holdings: {
      'TCS': Holding(
        symbol: 'TCS',
        quantity: quantity,
        averagePaise: price,
        investedPaise: total,
        isShort: true,
      ),
    },
    orders: [
      ExecutedOrder(
        id: 'TF-1',
        symbol: 'TCS',
        companyName: 'Tata Consultancy Services',
        side: OrderSide.short,
        quantity: quantity,
        pricePaise: price,
        totalPaise: total,
        executedAt: time,
      ),
    ],
  ).toMap();
}
