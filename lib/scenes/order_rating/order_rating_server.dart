import 'package:core/core.dart';

abstract interface class OrderRatingServer {
  /// `GET /orders/{id}` — itens e `rating` do pedido.
  Future<Order> order(String id);

  /// `GET /products/{id}` — `myReview` do café (para editar).
  Future<Product> product(String id);

  /// `PUT /orders/{id}/rating`.
  Future<MyReview> saveOrderRating(String orderId, int rating, String? comment);

  /// `PUT /me/reviews/products/{productId}`.
  Future<MyReview> saveProductReview(String productId, int rating, String? comment);
}

class DefaultOrderRatingServer implements OrderRatingServer {
  DefaultOrderRatingServer({
    required OrderRepository orderRepository,
    required CatalogRepository catalogRepository,
    required ReviewRepository reviewRepository,
  })  : _orders = orderRepository,
        _catalog = catalogRepository,
        _reviews = reviewRepository;

  final OrderRepository _orders;
  final CatalogRepository _catalog;
  final ReviewRepository _reviews;

  @override
  Future<Order> order(String id) => _orders.order(id);

  @override
  Future<Product> product(String id) => _catalog.product(id);

  @override
  Future<MyReview> saveOrderRating(String orderId, int rating, String? comment) =>
      _reviews.saveOrderRating(orderId, rating: rating, comment: comment);

  @override
  Future<MyReview> saveProductReview(String productId, int rating, String? comment) =>
      _reviews.saveProductReview(productId, rating: rating, comment: comment);
}
