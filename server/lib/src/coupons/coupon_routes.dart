import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../auth/rate_limiter.dart';
import '../cart/cart_service.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../validation/validator.dart';
import 'coupon_pricing.dart';
import 'coupon_service.dart';

/// Carteira e cupom do carrinho (022-A): `GET /me/coupons`, `PUT /me/coupons/{code}`,
/// `PUT`/`DELETE /me/cart/coupon`. Só a carteira e o carrinho do próprio token (R11).
class CouponRoutes {
  CouponRoutes(this.ctx);
  final AppContext ctx;

  Future<Result> _q(String sql, [Map<String, Object?> params = const {}]) => ctx.db.query(sql, params);

  Future<Response> wallet(Request request) async {
    final now = ctx.now().toUtc();
    final r = await _q('''
      SELECT c.code, c.rule_text, COALESCE(ac.expires_at, c.ends_at) AS expires, ac.status, ac.origin
        FROM account_coupons ac JOIN coupons c ON c.id = ac.coupon_id
       WHERE ac.user_id = @user AND ac.status IN ('available', 'reserved') AND ac.uses < c.uses_per_account
         AND COALESCE(ac.expires_at, c.ends_at) > @now AND c.starts_at <= @now
       ORDER BY expires, c.code''', {'user': request.userId, 'now': now});
    // 1.5.0 (022-B): usados e vencidos nos últimos 90 dias, mais recente primeiro.
    final h = await _q('''
      SELECT * FROM (
        SELECT c.code, c.rule_text, 'used' AS status, ac.used_at AS at, ac.used_order_id AS order_id
          FROM account_coupons ac JOIN coupons c ON c.id = ac.coupon_id
         WHERE ac.user_id = @user AND ac.used_at IS NOT NULL AND ac.used_at > @since
        UNION ALL
        SELECT c.code, c.rule_text, 'expired', COALESCE(ac.expires_at, c.ends_at), NULL
          FROM account_coupons ac JOIN coupons c ON c.id = ac.coupon_id
         WHERE ac.user_id = @user AND ac.status IN ('available', 'reserved') AND ac.uses < c.uses_per_account
           AND COALESCE(ac.expires_at, c.ends_at) <= @now AND COALESCE(ac.expires_at, c.ends_at) > @since
      ) t ORDER BY at DESC, code''', {'user': request.userId, 'now': now, 'since': now.subtract(const Duration(days: 90))});
    return jsonOk({
      'items': [for (final row in r) _coupon(row.toColumnMap(), now)],
      'history': [
        for (final row in h)
          {
            'code': row[0],
            'rule': row[1],
            'status': row[2],
            'date': utc(row[3] as DateTime),
            'orderId': row[4],
          },
      ],
    });
  }

  /// Salvar o cupom de uma promoção (idempotente).
  Future<Response> save(Request request, String raw) async {
    final userId = request.userId;
    final code = CouponCode.normalize(Uri.decodeComponent(raw));
    if (code == null) return validationError([Validator.field('code', 'format')]);
    final now = ctx.now().toUtc();
    final c = await CouponService.byCode(_q, userId, code);
    if (c == null) return apiError(404, 'coupon_not_found', CouponService.message('coupon_not_found', null));
    if (now.isAfter(c.expiresAt)) return CouponService.rejection('coupon_expired', c);
    await _q('''
      INSERT INTO account_coupons (user_id, coupon_id, origin, status, created_at)
      VALUES (@user, @coupon, 'promotion', 'available', @now) ON CONFLICT DO NOTHING''',
        {'user': userId, 'coupon': c.id, 'now': now});
    final r = await _q('''
      SELECT c.code, c.rule_text, COALESCE(ac.expires_at, c.ends_at) AS expires, ac.status, ac.origin
        FROM account_coupons ac JOIN coupons c ON c.id = ac.coupon_id
       WHERE ac.user_id = @user AND ac.coupon_id = @coupon''', {'user': userId, 'coupon': c.id});
    return jsonOk(_coupon(r.first.toColumnMap(), now));
  }

  /// Aplica (ou troca) o cupom do carrinho. Ordem: formato → bloqueio → existe → regras (R4, R5).
  Future<Response> apply(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final userId = request.userId;
    final delivery = request.url.queryParameters['deliveryType'] ?? 'deliver';
    final now = ctx.now().toUtc();
    final code = CouponCode.normalize(parsed.json!['code']);

    final outcome = await ctx.db.transaction<Response?>((tx) async {
      Future<Result> q(String sql, [Map<String, Object?> p = const {}]) => tx.execute(Sql.named(sql), parameters: p);
      await CartService.lock(tx, userId, now);
      final c = code == null ? null : await CouponService.byCode(q, userId, code);
      if (c == null || !c.inWallet) {
        final locked = await CouponService.lockedFor(q, userId, now);
        if (locked != null) return RateLimiter.tooManyAttempts(locked);
      }
      if (code == null) {
        await CouponService.recordAttempt(q, userId, now);
        return validationError([Validator.field('code', 'format')]);
      }
      if (c == null) {
        await CouponService.recordAttempt(q, userId, now);
        return CouponService.rejection('coupon_not_found', null);
      }
      final lines = [for (final r in await CartService.rows(q, userId)) r.priced];
      final reason = await CouponService.check(q, userId, c, lines, now);
      if (reason != null) return CouponService.rejection(reason, c);
      if (!c.inWallet) {
        await q('''
          INSERT INTO account_coupons (user_id, coupon_id, origin, status, created_at)
          VALUES (@user, @coupon, 'applied', 'available', @now) ON CONFLICT DO NOTHING''',
            {'user': userId, 'coupon': c.id, 'now': now});
      }
      await q('UPDATE carts SET coupon_id = @coupon WHERE user_id = @user', {'user': userId, 'coupon': c.id});
      return null;
    });
    // O 429 e as recusas também gravam a tentativa: a transação acima sempre confirma.
    return outcome ?? jsonOk(await CartService.cartJson(_q, userId, deliveryType: delivery, now: now));
  }

  Future<Response> remove(Request request) async {
    final delivery = request.url.queryParameters['deliveryType'] ?? 'deliver';
    await _q('UPDATE carts SET coupon_id = NULL WHERE user_id = @user', {'user': request.userId});
    return jsonOk(await CartService.cartJson(_q, request.userId, deliveryType: delivery, now: ctx.now().toUtc()));
  }

  static Map<String, Object?> _coupon(Map<String, dynamic> r, DateTime now) => {
        'code': r['code'],
        'rule': r['rule_text'],
        'expiresAt': utc(r['expires'] as DateTime),
        'status': r['status'],
        'origin': r['origin'],
        // 1.5.0 (022-B): vence em menos de 24 h.
        'expiresToday': (r['expires'] as DateTime).toUtc().difference(now) < const Duration(hours: 24),
      };
}
