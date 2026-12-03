import 'package:trading_app/features/watchlist/data/watchlist_store.dart';

class MemoryWatchlistStore implements WatchlistStore {
  Object? data;
  int writes = 0;

  @override
  Future<Object?> read() async => data;

  @override
  Future<void> write(Map<String, Object?> snapshot) async {
    data = snapshot;
    writes++;
  }
}
