import 'package:postgres/postgres.dart' show Sql, TxSession;
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../orders/order_routes.dart' show QueryFn;
import '../validation/validator.dart';
import 'admin_text.dart';
import 'audit_log.dart';

/// Moderação das avaliações (026 US5, R6): as de café podem ser bloqueadas (motivo interno; saem da
/// média e do total), desbloqueadas, excluídas (o cliente avalia de novo) e destacadas (1 por café,
/// no topo da lista pública). As de experiência do pedido (019) só se leem e se excluem.
class RatingAdminRoutes {
  RatingAdminRoutes(this.ctx);
  final AppContext ctx;

  static const pageSize = 20;
  static QueryFn _txq(TxSession tx) => (sql, [params = const {}]) => tx.execute(Sql.named(sql), parameters: params);

  static String? _utc(Object? v) => v == null ? null : (v as DateTime).toUtc().toIso8601String();

  /// `GET /admin/ratings?kind=product|order&productId&rating&withComment&blocked&featured&cursor`.
  Future<Response> list(Request request) async {
    final p = request.url.queryParameters;
    final kind = p['kind'] ?? 'product';
    final rating = p['rating'] == null ? null : int.tryParse(p['rating']!);
    final offset = int.tryParse(p['cursor'] ?? '0') ?? -1;
    bool? flag(String k) => switch (p[k]) { 'true' => true, 'false' => false, _ => null };
    final problems = [
      if (!const {'product', 'order'}.contains(kind)) Validator.field('kind', 'enum'),
      if (p['rating'] != null && (rating == null || rating < 1 || rating > 5)) Validator.field('rating', 'range'),
      if (p['productId'] != null) ...Validator.pathId(p['productId']!),
      for (final k in const ['withComment', 'blocked', 'featured'])
        if (p[k] != null && flag(k) == null) Validator.field(k, 'format'),
      if (offset < 0) Validator.field('cursor', 'format'),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    if (kind == 'order') {
      final rows = await ctx.db.query('''
        SELECT r.order_id, COALESCE(u.name, 'Cliente'), r.rating, r.comment, r.created_at
          FROM order_ratings r LEFT JOIN users u ON u.id = r.user_id
         WHERE (CAST(@rating AS INT) IS NULL OR r.rating = @rating)
           AND (CAST(@withComment AS BOOLEAN) IS NULL OR (r.comment IS NOT NULL) = @withComment)
         ORDER BY r.created_at DESC, r.order_id
         LIMIT ${pageSize + 1} OFFSET @offset''', {'rating': rating, 'withComment': flag('withComment'), 'offset': offset});
      return jsonOk({
        'items': [
          for (final r in rows.take(pageSize))
            {
              'id': r[0],
              'kind': 'order',
              'orderId': r[0],
              'authorName': r[1],
              'rating': r[2],
              'comment': r[3],
              'createdAt': _utc(r[4]),
              'blocked': false,
              'featured': false,
            },
        ],
        'nextCursor': rows.length > pageSize ? '${offset + pageSize}' : null,
      });
    }
    final rows = await ctx.db.query('''
      SELECT r.id, r.product_id, p.name, COALESCE(u.name, 'Cliente'), r.rating, r.comment, r.created_at,
             r.status = 'hidden', r.featured, r.block_reason
        FROM product_reviews r JOIN products p ON p.id = r.product_id LEFT JOIN users u ON u.id = r.user_id
       WHERE (CAST(@product AS TEXT) IS NULL OR r.product_id = @product)
         AND (CAST(@rating AS INT) IS NULL OR r.rating = @rating)
         AND (CAST(@withComment AS BOOLEAN) IS NULL OR (r.comment IS NOT NULL) = @withComment)
         AND (CAST(@blocked AS BOOLEAN) IS NULL OR (r.status = 'hidden') = @blocked)
         AND (CAST(@featured AS BOOLEAN) IS NULL OR r.featured = @featured)
       ORDER BY r.created_at DESC, r.id
       LIMIT ${pageSize + 1} OFFSET @offset''', {
      'product': p['productId'],
      'rating': rating,
      'withComment': flag('withComment'),
      'blocked': flag('blocked'),
      'featured': flag('featured'),
      'offset': offset,
    });
    return jsonOk({
      'items': [for (final r in rows.take(pageSize)) _productJson(r)],
      'nextCursor': rows.length > pageSize ? '${offset + pageSize}' : null,
    });
  }

  static Map<String, Object?> _productJson(List<Object?> r) => {
        'id': r[0],
        'kind': 'product',
        'productId': r[1],
        'productName': r[2],
        'authorName': r[3],
        'rating': r[4],
        'comment': r[5],
        'createdAt': _utc(r[6]),
        'blocked': r[7],
        'featured': r[8],
        'blockReason': r[9],
      };

  Future<Map<String, Object?>?> _one(QueryFn q, String id) async {
    final r = await q('''
      SELECT r.id, r.product_id, p.name, COALESCE(u.name, 'Cliente'), r.rating, r.comment, r.created_at,
             r.status = 'hidden', r.featured, r.block_reason
        FROM product_reviews r JOIN products p ON p.id = r.product_id LEFT JOIN users u ON u.id = r.user_id
       WHERE r.id = @id''', {'id': id});
    return r.isEmpty ? null : _productJson(r.first);
  }

  /// Aplica uma moderação numa transação e registra (FR-008).
  Future<Response> _moderate(Request request, String id, String action,
      Future<Response?> Function(QueryFn q, Map<String, Object?> before) apply) async {
    if (Validator.pathId(id).isNotEmpty) return _notFound();
    final now = ctx.now().toUtc();
    final outcome = await ctx.db.transaction<Object>((tx) async {
      final q = _txq(tx);
      final before = await _one(q, id);
      if (before == null) return _notFound();
      final refused = await apply(q, before);
      if (refused != null) return refused;
      await q('UPDATE product_reviews SET moderated_by = @admin, moderated_at = @now WHERE id = @id',
          {'id': id, 'admin': request.userId, 'now': now});
      final after = (await _one(q, id))!;
      await AuditLog.record(q,
          adminId: request.userId, action: action, targetType: 'rating', targetId: id, before: before, after: after, now: now);
      return after;
    });
    return outcome is Response ? outcome : jsonOk(outcome as Map<String, Object?>);
  }

  /// `POST /admin/ratings/{id}/block` `{ reason }`: sai do público e da média; perde o destaque.
  Future<Response> block(Request request, String id) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final reason = parsed.json!['reason'];
    final problems = AdminText.check(reason, 'reason', 1, 250, required: true);
    if (problems.isNotEmpty) return validationError(problems);
    return _moderate(request, id, 'rating.block', (q, before) async {
      await q("UPDATE product_reviews SET status = 'hidden', featured = false, block_reason = @reason WHERE id = @id",
          {'id': id, 'reason': AdminText.clean(reason as String)});
      return null;
    });
  }

  /// `POST /admin/ratings/{id}/unblock`.
  Future<Response> unblock(Request request, String id) => _moderate(request, id, 'rating.unblock', (q, before) async {
        if (before['blocked'] != true) return apiError(409, 'rating_not_blocked', 'Esta avaliação não está bloqueada.');
        await q("UPDATE product_reviews SET status = 'visible', block_reason = NULL WHERE id = @id", {'id': id});
        return null;
      });

  /// `POST /admin/ratings/{id}/feature`: troca o destaque do café (1 por café).
  Future<Response> feature(Request request, String id) => _moderate(request, id, 'rating.feature', (q, before) async {
        if (before['blocked'] == true) {
          return apiError(409, 'rating_blocked', 'Desbloqueie a avaliação antes de destacá-la.');
        }
        await q('UPDATE product_reviews SET featured = false WHERE product_id = @p AND featured', {'p': before['productId']});
        await q('UPDATE product_reviews SET featured = true WHERE id = @id', {'id': id});
        return null;
      });

  /// `DELETE /admin/ratings/{id}`: avaliação de café (o cliente pode avaliar de novo) ou do pedido
  /// (id = id do pedido).
  Future<Response> delete(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _notFound();
    final now = ctx.now().toUtc();
    final found = await ctx.db.transaction<bool>((tx) async {
      final q = _txq(tx);
      final product = await _one(q, id);
      if (product != null) {
        await q('DELETE FROM product_reviews WHERE id = @id', {'id': id});
        await AuditLog.record(q,
            adminId: request.userId, action: 'rating.delete', targetType: 'rating', targetId: id, before: product, now: now);
        return true;
      }
      final order = await q('SELECT rating, comment FROM order_ratings WHERE order_id = @id', {'id': id});
      if (order.isEmpty) return false;
      await q('DELETE FROM order_ratings WHERE order_id = @id', {'id': id});
      await AuditLog.record(q,
          adminId: request.userId,
          action: 'rating.delete',
          targetType: 'rating',
          targetId: id,
          before: {'kind': 'order', 'rating': order.first[0], 'comment': order.first[1]},
          now: now);
      return true;
    });
    return found ? noContent() : _notFound();
  }

  static Response _notFound() => apiError(404, 'rating_not_found', 'Avaliação não encontrada.');
}
