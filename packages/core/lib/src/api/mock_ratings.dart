import '../models/models.dart';
import '../reviews/review_text.dart';
import 'api_client.dart';
import 'mock_database.dart';
import 'mock_validation.dart';

/// Avaliações no simulador (019), com as mesmas regras do servidor: só quem recebeu o café
/// avalia; uma por café e uma por pedido; repetir edita.
class MockRatings {
  MockRatings(this._db);
  final MockDatabase _db;

  /// pedido → avaliação do pedido.
  final Map<String, Json> _orderRatings = {};
  int _seq = 1000;

  /// 026: avaliações de pedido para a moderação do ADM (mais nova primeiro).
  List<Json> get orderRatingsList => [
        for (final e in _orderRatings.entries)
          {
            ...e.value,
            'orderId': e.key,
            'userId': _db.allOrdersRaw.where((o) => o['id'] == e.key).firstOrNull?['userId'],
          },
      ]..sort((a, b) => '${b['createdAt']}'.compareTo('${a['createdAt']}'));

  /// 026: o ADM exclui a avaliação do pedido; devolve a removida ou `null`.
  Json? removeOrderRating(String orderId) => _orderRatings.remove(orderId);

  void reset() {
    _orderRatings.clear();
    _seq = 1000;
  }

  static const received = {'delivered', 'completed', 'picked_up'};

  Iterable<Json> _receivedOrders(String userId) =>
      _db.ordersOf(userId).where((o) => received.contains(o['status']));

  static bool _hasProduct(Json order, String productId) =>
      ((order['items'] as List?) ?? const []).any((i) => (i as Map)['productId'] == productId);

  /// O cliente recebeu um pedido com o café?
  bool bought(String userId, String productId) => _receivedOrders(userId).any((o) => _hasProduct(o, productId));

  Json? _mine(String userId, String productId) =>
      _db.catalog.reviews.where((r) => r['userId'] == userId && r['productId'] == productId).firstOrNull;

  static Json _myJson(Json r) => {
        'rating': r['rating'],
        'comment': r['comment'],
        'status': r['status'] ?? 'visible',
        'updatedAt': r['updatedAt'] ?? r['createdAt'],
      };

  /// `canReview` e `myReview` do detalhe do café.
  Json productState(String userId, String productId) {
    final mine = _mine(userId, productId);
    return {'canReview': bought(userId, productId), 'myReview': mine == null ? null : _myJson(mine)};
  }

  /// `Order.rating`: `null` se o pedido não foi recebido.
  Json? orderState(Json order) {
    if (!received.contains(order['status'])) return null;
    final userId = order['userId'] as String;
    final rated = _orderRatings[order['id']];
    final pending = <String>{
      for (final i in (order['items'] as List? ?? const []))
        if (_mine(userId, (i as Map)['productId'] as String) == null) i['productId'] as String,
    }.toList()
      ..sort();
    return {'orderRated': rated != null, 'rating': rated == null ? null : _myJson(rated), 'pendingProductIds': pending};
  }

  /// O pedido com `rating` (para as respostas de pedido).
  Json decorate(Json order) => {...order, 'rating': orderState(order)};

  (ApiResponse? error, int rating, String? comment) _parse(Json body) {
    final problems = <Json>[
      for (final k in body.keys)
        if (k != 'rating' && k != 'comment') MockValidation.field(k, 'unknown'),
    ];
    final rating = body['rating'];
    if (rating == null) {
      problems.add(MockValidation.field('rating', 'required'));
    } else if (rating is! int) {
      problems.add(MockValidation.field('rating', 'type'));
    } else if (rating < 1 || rating > 5) {
      problems.add(MockValidation.field('rating', 'range'));
    }
    final raw = body['comment'];
    String? comment;
    if (raw != null && raw is! String) {
      problems.add(MockValidation.field('comment', 'type'));
    } else {
      comment = ReviewText.clean(raw as String?);
      if (comment != null && ReviewText.count(comment) > ReviewText.max) {
        problems.add(MockValidation.field('comment', 'length'));
      }
    }
    if (problems.isNotEmpty) return (MockDatabase.validation(problems), 0, null);
    return (null, rating as int, comment);
  }

  /// `PUT /me/reviews/products/{productId}`.
  ApiResponse saveProduct(String userId, String productId, Json body) {
    final idProblems = MockValidation.pathId(productId);
    if (idProblems.isNotEmpty) return MockDatabase.validation(idProblems);
    final (error, rating, comment) = _parse(body);
    if (error != null) return error;
    if (_db.findProduct(productId) == null) return _error(404, 'product_not_found', 'Produto não encontrado.');
    final origin = _receivedOrders(userId).where((o) => _hasProduct(o, productId)).toList()
      ..sort((a, b) => (b['createdAt'] as String).compareTo(a['createdAt'] as String));
    if (origin.isEmpty) return _error(403, 'review_not_allowed', 'Só quem comprou pode avaliar.');
    final now = _db.now().toUtc().toIso8601String();
    final mine = _mine(userId, productId);
    if (mine == null) {
      _db.catalog.reviews.add({
        'id': 'rv_${_seq++}',
        'productId': productId,
        'userId': userId,
        'rating': rating,
        'comment': comment,
        'createdAt': now,
        'updatedAt': now,
        'orderId': origin.first['id'],
        'status': 'visible',
      });
    } else {
      mine
        ..['rating'] = rating
        ..['comment'] = comment
        ..['orderId'] = origin.first['id']
        ..['updatedAt'] = now;
    }
    return ApiResponse(200, _myJson(_mine(userId, productId)!));
  }

  /// `PUT /orders/{id}/rating` (o dono já foi conferido).
  ApiResponse saveOrder(Json order, Json body) {
    final (error, rating, comment) = _parse(body);
    if (error != null) return error;
    if (!received.contains(order['status'])) {
      return _error(409, 'order_not_received', 'Você poderá avaliar quando receber o pedido.');
    }
    final now = _db.now().toUtc().toIso8601String();
    final saved = _orderRatings.putIfAbsent(order['id'] as String, () => {'createdAt': now});
    saved
      ..['rating'] = rating
      ..['comment'] = comment
      ..['updatedAt'] = now;
    return ApiResponse(200, _myJson(saved));
  }

  static ApiResponse _error(int status, String code, String message) => ApiResponse(status, {
        'error': {'code': code, 'message': message},
      });
}
