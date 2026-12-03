import 'package:core/core.dart';

abstract interface class ProductDetailServer {
  /// `GET /products/{id}`
  Future<Product> product(String id);

  /// `GET /products/{id}/reviews?offset=&limit=5` (006 R8), carregada à parte.
  Future<ReviewPage> reviews(String id, {int offset = 0});
}

class DefaultProductDetailServer implements ProductDetailServer {
  DefaultProductDetailServer({required CatalogRepository catalogRepository})
      : _catalog = catalogRepository;

  final CatalogRepository _catalog;

  @override
  Future<Product> product(String id) => _catalog.product(id);

  @override
  Future<ReviewPage> reviews(String id, {int offset = 0}) => _catalog.reviews(id, offset: offset);
}
