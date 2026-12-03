import 'dart:async';

import 'package:get/get.dart';

import '../data/watchlist_store.dart';
import '../models/watchlist_config.dart';

class WatchlistController extends GetxController {
  WatchlistController({
    required WatchlistStore store,
    required Iterable<String> validSymbols,
  })  : _store = store,
        _validSymbols = Set.unmodifiable(validSymbols);

  static const maxNameLength = 40;

  final WatchlistStore _store;
  final Set<String> _validSymbols;
  final _config = Rxn<WatchlistConfig>();
  final _storageError = RxnString();
  Future<void>? _restoring;
  Future<void> _pendingSave = Future.value();
  int _lastId = 0;

  List<Watchlist> get lists => _config.value?.lists ?? const [];
  Watchlist? get active => _config.value?.active;
  String? get storageError => _storageError.value;
  Future<void> get ready => _restoring ??= _restore();
  Future<void> get pendingSave => _pendingSave;

  @override
  void onInit() {
    super.onInit();
    unawaited(ready);
  }

  Future<void> _restore() async {
    WatchlistConfig config;
    try {
      config = WatchlistConfig.restore(await _store.read(), _validSymbols);
    } catch (_) {
      config = WatchlistConfig.defaults();
      if (!isClosed) _storageError.value = 'Could not load saved watchlists.';
    }
    if (!isClosed) _config.value = config;
  }

  String? nameError(String rawName, {String? exceptId}) {
    final name = rawName.trim();
    if (name.isEmpty) return 'Enter a watchlist name.';
    if (name.length > maxNameLength) return 'Use 40 characters or fewer.';
    if (lists.any((list) =>
        list.id != exceptId && list.name.toLowerCase() == name.toLowerCase())) {
      return 'A watchlist already uses that name.';
    }
    return null;
  }

  String? create(String rawName) {
    if (active == null || nameError(rawName) != null) return null;
    var next = DateTime.now().microsecondsSinceEpoch;
    if (next <= _lastId) next = _lastId + 1;
    while (_find('list-$next') != null) {
      next++;
    }
    _lastId = next;
    final list = Watchlist(id: 'list-$next', name: rawName.trim());
    _commit(WatchlistConfig([...lists, list], list.id));
    return list.id;
  }

  bool rename(String id, String rawName) {
    final list = _find(id);
    if (list == null || nameError(rawName, exceptId: id) != null) return false;
    final name = rawName.trim();
    if (name != list.name) _replace(list.copyWith(name: name));
    return true;
  }

  bool delete(String id) {
    if (lists.length <= 1 || _find(id) == null) return false;
    final remaining = lists.where((list) => list.id != id).toList();
    final activeId = active!.id;
    _commit(WatchlistConfig(
        remaining, activeId == id ? remaining.first.id : activeId));
    return true;
  }

  void select(String id) {
    if (id == active?.id || _find(id) == null) return;
    _commit(WatchlistConfig(lists, id));
  }

  void addStocks(String id, Iterable<String> symbols) {
    final list = _find(id);
    if (list == null) return;
    final updated = {...list.symbols, ...symbols.where(_validSymbols.contains)};
    if (updated.length != list.symbols.length) {
      _replace(list.copyWith(symbols: updated));
    }
  }

  void removeStock(String id, String symbol) {
    final list = _find(id);
    if (list == null || !list.symbols.contains(symbol)) return;
    _replace(
        list.copyWith(symbols: list.symbols.where((item) => item != symbol)));
  }

  // Flutter reports the insertion index before removing the original item.
  void reorder(String id, int oldIndex, int newIndex) {
    final list = _find(id);
    if (list == null) return;
    final length = list.symbols.length;
    if (oldIndex < 0 ||
        oldIndex >= length ||
        newIndex < 0 ||
        newIndex > length) {
      return;
    }
    final target = newIndex > oldIndex ? newIndex - 1 : newIndex;
    if (oldIndex == target) return;
    final updated = list.symbols.toList();
    final symbol = updated.removeAt(oldIndex);
    updated.insert(target, symbol);
    _replace(list.copyWith(symbols: updated));
  }

  Watchlist? _find(String id) =>
      lists.firstWhereOrNull((list) => list.id == id);

  void _replace(Watchlist updated) {
    _commit(WatchlistConfig(
      lists.map((list) => list.id == updated.id ? updated : list),
      active!.id,
    ));
  }

  void _commit(WatchlistConfig config) {
    _config.value = config;
    final snapshot = config.toMap();
    // Serialize writes so quick edits cannot overwrite a newer configuration.
    _pendingSave = _pendingSave.then((_) async {
      try {
        await _store.write(snapshot);
        if (!isClosed) _storageError.value = null;
      } catch (_) {
        if (!isClosed) {
          _storageError.value = 'Could not save watchlist changes.';
        }
      }
    });
  }

  @override
  void onClose() {
    _config.close();
    _storageError.close();
    super.onClose();
  }
}
