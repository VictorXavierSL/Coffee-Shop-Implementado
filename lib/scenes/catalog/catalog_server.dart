import 'package:core/core.dart';

abstract interface class CatalogServer {
  /// `GET /categories`
  Future<List<ProductCategory>> categories();

  /// `GET /catalog/products?categoryId=&offset=` (031 US3).
  Future<ProductPage> page({String? categoryId, int offset = 0});
}

class DefaultCatalogServer implements CatalogServer {
  DefaultCatalogServer({required CatalogRepository catalogRepository}) : _catalog = catalogRepository;

  final CatalogRepository _catalog;

  @override
  Future<List<ProductCategory>> categories() => _catalog.categories();

  @override
  Future<ProductPage> page({String? categoryId, int offset = 0}) =>
      _catalog.page(categoryId: categoryId, offset: offset);
}
