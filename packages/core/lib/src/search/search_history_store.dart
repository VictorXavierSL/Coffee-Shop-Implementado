import 'search_text.dart';

/// Histórico de buscas do aparelho (031 FR-008, research R6): últimas 5, a mais nova primeiro,
/// sem repetir pela forma normalizada ("cafe" e "Café" contam como uma, com a grafia mais nova).
/// Nunca vai ao servidor. No celular fica no cofre do sistema (`SecureSearchHistory`, no app);
/// na web e nos testes, em memória ([MemorySearchHistory]).
abstract class SearchHistoryStore {
  static const maxEntries = 5;

  Future<List<String>> read();
  Future<void> add(String term);
  Future<void> clear();

  /// Regra comum: [term] no topo, sem repetir, no máximo [maxEntries].
  static List<String> merge(List<String> current, String term) {
    final clean = SearchText.clean(term);
    if (clean.isEmpty) return current;
    final key = SearchText.normalize(clean);
    return [
      clean,
      ...current.where((t) => SearchText.normalize(t) != key),
    ].take(maxEntries).toList();
  }
}

class MemorySearchHistory implements SearchHistoryStore {
  List<String> _items = const [];

  @override
  Future<List<String>> read() async => List.unmodifiable(_items);

  @override
  Future<void> add(String term) async => _items = SearchHistoryStore.merge(_items, term);

  @override
  Future<void> clear() async => _items = const [];
}
