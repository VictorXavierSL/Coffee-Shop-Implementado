import 'package:core/core.dart';

abstract interface class PromotionProductsServer {
  /// `GET /promotions/{id}/products` (022-A).
  Future<List<Product>> products(String promotionId);
}

class DefaultPromotionProductsServer implements PromotionProductsServer {
  DefaultPromotionProductsServer({required CatalogRepository catalog}) : _catalog = catalog;

  final CatalogRepository _catalog;

  @override
  Future<List<Product>> products(String promotionId) => _catalog.promotionProducts(promotionId);
}
