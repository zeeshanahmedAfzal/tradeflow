import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:trading_app/core/market/models/stock_universe.dart';
import 'package:trading_app/features/watchlist/controllers/watchlist_controller.dart';
import 'package:trading_app/features/watchlist/data/watchlist_store.dart';

import 'support/memory_watchlist_store.dart';

final symbols = stockUniverse.map((stock) => stock.symbol);

void main() {
  late MemoryWatchlistStore store;
  late WatchlistController controller;

  setUp(() async {
    store = MemoryWatchlistStore();
    controller = WatchlistController(store: store, validSymbols: symbols);
    await controller.ready;
  });

  test('creates multiple lists, selects them, and validates names', () async {
    expect(controller.active!.name, 'Favorites');
    expect(controller.active!.symbols, isEmpty);
    expect(controller.nameError('  '), isNotNull);
    expect(controller.nameError(' favorites '), isNotNull);

    final first = controller.create('  Technology  ')!;
    final second = controller.create('Banks')!;
    expect(controller.lists.map((list) => list.name),
        ['Favorites', 'Technology', 'Banks']);
    expect(controller.active!.id, second);
    controller.select(first);
    expect(controller.active!.id, first);
    await controller.pendingSave;
  });

  test('renames and deletes lists, falling back to a valid selection',
      () async {
    final id = controller.create('Growth')!;
    expect(controller.rename(id, ' favorites '), isFalse);
    expect(controller.rename(id, '  Growth stocks '), isTrue);
    expect(controller.active!.name, 'Growth stocks');
    expect(controller.delete(id), isTrue);
    expect(controller.active!.name, 'Favorites');
    expect(controller.delete(controller.active!.id), isFalse);
    expect(controller.lists, hasLength(1));
    await controller.pendingSave;
  });

  test('adds unique valid stocks per list and removes by symbol', () async {
    final first = controller.active!.id;
    controller.addStocks(first, ['TCS', 'TCS', 'UNKNOWN', 'INFY']);
    expect(controller.active!.symbols, ['TCS', 'INFY']);
    final second = controller.create('Technology')!;
    controller.addStocks(second, ['TCS']);
    expect(controller.active!.symbols, ['TCS']);
    controller.removeStock(first, 'TCS');
    expect(controller.active!.symbols, ['TCS']);
    controller.select(first);
    expect(controller.active!.symbols, ['INFY']);
    await controller.pendingSave;
  });

  test('reorders from first to last and back, with no writes for no-ops',
      () async {
    final id = controller.active!.id;
    controller.addStocks(id, ['TCS', 'INFY', 'LT']);
    controller.reorder(id, 0, 3);
    expect(controller.active!.symbols, ['INFY', 'LT', 'TCS']);
    controller.reorder(id, 2, 0);
    expect(controller.active!.symbols, ['TCS', 'INFY', 'LT']);
    controller.reorder(id, 0, 1);
    controller.addStocks(id, ['TCS']);
    await controller.pendingSave;
    expect(store.writes, 3);
  });

  test('restores lists, names, ordering and selection from a reopened Hive box',
      () async {
    final directory = await Directory.systemTemp.createTemp('tradeflow-hive-');
    Hive.init(directory.path);
    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });
    final initial = WatchlistController(
      store: HiveWatchlistStore(openBox: () => Hive.openBox('watchlist_test')),
      validSymbols: symbols,
    );
    await initial.ready;
    final id = initial.create('Growth')!;
    initial.rename(id, 'Long term');
    initial.addStocks(id, ['LT', 'TCS', 'INFY']);
    initial.reorder(id, 0, 3);
    await initial.pendingSave;
    await Hive.close();

    final restored = WatchlistController(
      store: HiveWatchlistStore(openBox: () => Hive.openBox('watchlist_test')),
      validSymbols: symbols,
    );
    await restored.ready;
    expect(restored.lists.map((list) => list.name), ['Favorites', 'Long term']);
    expect(restored.active!.id, id);
    expect(restored.active!.symbols, ['TCS', 'INFY', 'LT']);
  });

  test(
      'falls back on corrupt or outdated snapshots and validates saved symbols',
      () async {
    final corrupt = MemoryWatchlistStore()..data = {'version': 99, 'lists': []};
    final fallback = WatchlistController(store: corrupt, validSymbols: symbols);
    await fallback.ready;
    expect(fallback.active!.name, 'Favorites');
    expect(fallback.active!.symbols, isEmpty);

    final partiallyValid = MemoryWatchlistStore()
      ..data = {
        'version': 1,
        'activeId': 'missing',
        'lists': [
          'broken',
          {
            'id': 'valid',
            'name': ' Tech ',
            'symbols': ['TCS', 'BOGUS', 1, 'TCS', 'INFY']
          },
          {
            'id': 'duplicate',
            'name': 'tech',
            'symbols': ['ITC']
          },
        ],
      };
    final restored =
        WatchlistController(store: partiallyValid, validSymbols: symbols);
    await restored.ready;
    expect(restored.lists, hasLength(1));
    expect(restored.active!.id, 'valid');
    expect(restored.active!.symbols, ['TCS', 'INFY']);
  });
}
