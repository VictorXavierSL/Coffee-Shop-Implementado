import 'package:core/core.dart';

abstract interface class SearchServer {
  /// `GET /catalog/products?q=&offset=` (031).
  Future<ProductPage> search(String query, {int offset = 0});

  /// `GET /catalog/popular`: "Mais pedidos" quando o campo está vazio.
  Future<List<Product>> popular();

  /// Histórico do aparelho (nunca vai ao servidor, 031 R6).
  Future<List<String>> history();
  Future<void> remember(String term);
  Future<void> clearHistory();
}

class DefaultSearchServer implements SearchServer {
  DefaultSearchServer({required CatalogRepository catalogRepository, required SearchHistoryStore history})
      : _catalog = catalogRepository,
        _history = history;

  final CatalogRepository _catalog;
  final SearchHistoryStore _history;

  @override
  Future<ProductPage> search(String query, {int offset = 0}) => _catalog.page(query: query, offset: offset);

  @override
  Future<List<Product>> popular() => _catalog.popular();

  @override
  Future<List<String>> history() => _history.read();

  @override
  Future<void> remember(String term) => _history.add(term);

  @override
  Future<void> clearHistory() => _history.clear();
}
