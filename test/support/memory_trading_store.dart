import 'dart:async';

import 'package:trading_app/core/trading/trading_store.dart';

class MemoryTradingStore implements TradingStore {
  Object? saved;
  bool failReads = false;
  bool failWrites = false;
  Completer<void>? writeGate;
  int writes = 0;

  @override
  Future<Object?> read() async {
    if (failReads) throw StateError('Read failed');
    return saved;
  }

  @override
  Future<void> write(Map<String, Object?> snapshot) async {
    final gate = writeGate;
    if (gate != null) await gate.future;
    if (failWrites) throw StateError('Write failed');
    saved = snapshot;
    writes++;
  }
}
