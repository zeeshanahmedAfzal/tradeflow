import 'package:hive_flutter/hive_flutter.dart';

import '../storage/local_hive.dart';

abstract interface class TradingStore {
  Future<Object?> read();
  Future<void> write(Map<String, Object?> snapshot);
}

class HiveTradingStore implements TradingStore {
  HiveTradingStore({Future<Box<dynamic>> Function()? openBox})
      : _openBox = openBox ?? (() => openLocalHiveBox('tradeflow_trading'));

  static const _accountKey = 'account';
  final Future<Box<dynamic>> Function() _openBox;

  @override
  Future<Object?> read() async => (await _openBox()).get(_accountKey);

  @override
  Future<void> write(Map<String, Object?> snapshot) async {
    await (await _openBox()).put(_accountKey, snapshot);
  }
}
