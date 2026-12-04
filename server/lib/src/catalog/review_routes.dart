import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../orders/order_routes.dart';
import '../validation/text_rules.dart';
import '../validation/validator.dart';

/// Avaliações (019): dos cafés, só por quem recebeu um pedido com o café, e da experiência do
/// pedido. Uma por café e uma por pedido; repetir edita (idempotente). Consultas sempre
/// parametrizadas; o comentário é guardado e devolvido como texto (research R4).
class ReviewRoutes {
  ReviewRoutes(this.ctx);
  final AppContext ctx;

  /// Pedido "recebido" (019 R2): entregue, concluído ou retirado.
  static const receivedStatuses = ['delivered', 'completed', 'picked_up'];
  static const _received = "('delivered', 'completed', 'picked_up')";

  /// `PUT /me/reviews/products/{productId}`.
  Future<Response> saveProductReview(Request request, String productId) async {
    final idProblems = Validator.pathId(productId);
    if (idProblems.isNotEmpty) return validationError(idProblems);
    final parsed = _parse(request, TextRules.reviewMax);
    if (parsed.error != null) return parsed.error!;
    final exists = await ctx.db.query('SELECT 1 FROM products WHERE id = @id', {'id': productId});
    if (exists.isEmpty) return apiError(404, 'product_not_found', 'Produto não encontrado.');
    final userId = request.userId;
    final order = await ctx.db.query('''
      SELECT o.id FROM orders o
       WHERE o.user_id = @user AND o.status IN $_received
         AND EXISTS (SELECT 1 FROM order_items i WHERE i.order_id = o.id AND i.product_id = @product)
       ORDER BY o.created_at DESC, o.id DESC LIMIT 1''', {'user': userId, 'product': productId});
    if (order.isEmpty) {
      return apiError(403, 'review_not_allowed', 'Só quem comprou pode avaliar.');
    }
    final now = ctx.now().toUtc();
    final r = await ctx.db.query('''
      INSERT INTO product_reviews (id, product_id, user_id, rating, comment, order_id, created_at, updated_at)
      VALUES ('rv_' || nextval('product_review_seq'), @product, @user, @rating, @comment, @order, @now, @now)
      ON CONFLICT (product_id, user_id) DO UPDATE
         SET rating = EXCLUDED.rating, comment = EXCLUDED.comment, order_id = EXCLUDED.order_id,
             updated_at = EXCLUDED.updated_at
      RETURNING rating, comment, status, updated_at''', {
      'product': productId,
      'user': userId,
      'rating': parsed.rating,
      'comment': parsed.comment,
      'order': order.first[0],
      'now': now,
    });
    return jsonOk(myReviewJson(r.first.toColumnMap()));
  }

  /// `PUT /orders/{id}/rating`.
  Future<Response> saveOrderRating(Request request, String orderId) async {
    final idProblems = Validator.pathId(orderId);
    if (idProblems.isNotEmpty) return validationError(idProblems);
    final parsed = _parse(request, TextRules.orderRatingMax);
    if (parsed.error != null) return parsed.error!;
    final o = await ctx.db.query('SELECT user_id, status FROM orders WHERE id = @id', {'id': orderId});
    if (o.isEmpty || o.first[0] != request.userId) {
      return apiError(404, 'order_not_found', 'Pedido não encontrado.');
    }
    if (!receivedStatuses.contains(o.first[1])) {
      return apiError(409, 'order_not_received', 'Você poderá avaliar quando receber o pedido.');
    }
    final now = ctx.now().toUtc();
    final r = await ctx.db.query('''
      INSERT INTO order_ratings (order_id, user_id, rating, comment, created_at, updated_at)
      VALUES (@order, @user, @rating, @comment, @now, @now)
      ON CONFLICT (order_id) DO UPDATE
         SET rating = EXCLUDED.rating, comment = EXCLUDED.comment, updated_at = EXCLUDED.updated_at
      RETURNING rating, comment, 'visible' AS status, updated_at''', {
      'order': orderId,
      'user': request.userId,
      'rating': parsed.rating,
      'comment': parsed.comment,
      'now': now,
    });
    return jsonOk(myReviewJson(r.first.toColumnMap()));
  }

  ({Response? error, int rating, String? comment}) _parse(Request request, int max) {
    final body = jsonBody(request);
    if (body.error != null) return (error: body.error, rating: 0, comment: null);
    final json = body.json!;
    final problems = <Map<String, String>>[
      for (final k in json.keys)
        if (k != 'rating' && k != 'comment') Validator.field(k, 'unknown'),
    ];
    final rating = json['rating'];
    if (rating == null) {
      problems.add(Validator.field('rating', 'required'));
    } else if (rating is! int) {
      problems.add(Validator.field('rating', 'type'));
    } else if (rating < 1 || rating > 5) {
      problems.add(Validator.field('rating', 'range'));
    }
    final comment = TextRules.reviewComment(json['comment'], max: max);
    if (comment.problem != null) problems.add(Validator.field('comment', comment.problem!));
    if (problems.isNotEmpty) return (error: validationError(problems), rating: 0, comment: null);
    return (error: null, rating: rating as int, comment: comment.value);
  }

  static Map<String, Object?> myReviewJson(Map<String, dynamic> r) => {
        'rating': r['rating'],
        'comment': r['comment'],
        'status': r['status'],
        'updatedAt': utc(r['updated_at'] as DateTime),
      };

  /// `canReview` e `myReview` do café para o cliente (`ProductDetail`, 1.4.0).
  static Future<Map<String, Object?>> productState(QueryFn q, String productId, String userId) async {
    final r = await q('''
      SELECT EXISTS (SELECT 1 FROM orders o JOIN order_items i ON i.order_id = o.id
                      WHERE o.user_id = @user AND i.product_id = @product AND o.status IN $_received),
             pr.rating, pr.comment, pr.status, pr.updated_at
        FROM (SELECT 1) one
        LEFT JOIN product_reviews pr ON pr.product_id = @product AND pr.user_id = @user''',
        {'user': userId, 'product': productId});
    final row = r.first.toColumnMap();
    return {
      'canReview': row['exists'] as bool,
      'myReview': row['rating'] == null ? null : myReviewJson(row),
    };
  }

  /// `Order.rating` (1.4.0): `null` se o pedido não foi recebido.
  static Future<Map<String, Object?>?> orderState(QueryFn q, String orderId, String userId, String status) async {
    if (!receivedStatuses.contains(status)) return null;
    final rated = await q('SELECT rating, comment, updated_at FROM order_ratings WHERE order_id = @id', {'id': orderId});
    final pending = await q('''
      SELECT DISTINCT i.product_id FROM order_items i
       WHERE i.order_id = @id
         AND NOT EXISTS (SELECT 1 FROM product_reviews pr WHERE pr.product_id = i.product_id AND pr.user_id = @user)
       ORDER BY i.product_id''', {'id': orderId, 'user': userId});
    return {
      'orderRated': rated.isNotEmpty,
      'rating': rated.isEmpty ? null : myReviewJson({...rated.first.toColumnMap(), 'status': 'visible'}),
      'pendingProductIds': [for (final p in pending) p[0]],
    };
  }
}
