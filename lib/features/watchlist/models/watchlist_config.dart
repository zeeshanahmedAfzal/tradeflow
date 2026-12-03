class Watchlist {
  Watchlist({
    required this.id,
    required this.name,
    Iterable<String> symbols = const [],
  }) : symbols = List.unmodifiable(symbols);

  final String id;
  final String name;
  final List<String> symbols;

  Watchlist copyWith({String? name, Iterable<String>? symbols}) => Watchlist(
        id: id,
        name: name ?? this.name,
        symbols: symbols ?? this.symbols,
      );

  Map<String, Object?> toMap() => {'id': id, 'name': name, 'symbols': symbols};
}

class WatchlistConfig {
  WatchlistConfig(Iterable<Watchlist> lists, this.activeId)
      : lists = List.unmodifiable(lists);

  factory WatchlistConfig.defaults() => WatchlistConfig(
        [Watchlist(id: 'favorites', name: 'Favorites')],
        'favorites',
      );

  static WatchlistConfig restore(Object? raw, Set<String> validSymbols) {
    if (raw is! Map || raw['version'] != 1 || raw['lists'] is! List) {
      return WatchlistConfig.defaults();
    }

    final lists = <Watchlist>[];
    final ids = <String>{};
    final names = <String>{};
    for (final entry in raw['lists'] as List) {
      if (entry is! Map) continue;
      final id = entry['id'];
      final rawName = entry['name'];
      final savedSymbols = entry['symbols'];
      if (id is! String || id.trim().isEmpty || rawName is! String) continue;
      final name = rawName.trim();
      final foldedName = name.toLowerCase();
      if (name.isEmpty || ids.contains(id) || names.contains(foldedName)) {
        continue;
      }
      ids.add(id);
      names.add(foldedName);
      lists.add(Watchlist(
        id: id,
        name: name,
        symbols: savedSymbols is List
            ? savedSymbols
                .whereType<String>()
                .where(validSymbols.contains)
                .toSet()
            : const [],
      ));
    }
    if (lists.isEmpty) return WatchlistConfig.defaults();

    final selected = raw['activeId'];
    return WatchlistConfig(
      lists,
      selected is String && ids.contains(selected) ? selected : lists.first.id,
    );
  }

  final List<Watchlist> lists;
  final String activeId;

  Watchlist get active => lists.firstWhere((list) => list.id == activeId);

  Map<String, Object?> toMap() => {
        'version': 1,
        'activeId': activeId,
        'lists': [for (final list in lists) list.toMap()],
      };
}
