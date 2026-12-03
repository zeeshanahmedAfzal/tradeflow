import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/storage/local_hive.dart';

abstract interface class WatchlistStore {
  Future<Object?> read();
  Future<void> write(Map<String, Object?> snapshot);
}

class HiveWatchlistStore implements WatchlistStore {
  HiveWatchlistStore({Future<Box<dynamic>> Function()? openBox})
      : _openBox = openBox ?? (() => openLocalHiveBox(_boxName));

  static const _boxName = 'tradeflow_watchlists';
  static const _recordKey = 'configuration';

  final Future<Box<dynamic>> Function() _openBox;

  @override
  Future<Object?> read() async => (await _openBox()).get(_recordKey);

  @override
  Future<void> write(Map<String, Object?> snapshot) async {
    await (await _openBox()).put(_recordKey, snapshot);
  }
}
