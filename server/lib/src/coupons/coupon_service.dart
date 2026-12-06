import 'package:shelf/shelf.dart';

import '../http/responses.dart';
import '../orders/order_routes.dart' show QueryFn;
import '../orders/pricing.dart';
import 'coupon_pricing.dart';

/// Linha de `coupons` com a carteira da conta (022-A data-model).
class CouponRow {
  CouponRow(Map<String, dynamic> r)
      : id = r['id'] as String,
        code = r['code'] as String,
        kind = r['kind'] as String,
        valueCents = r['value_cents'] as int,
        minCents = r['min_cents'] as int?,
        startsAt = (r['starts_at'] as DateTime).toUtc(),
        endsAt = (r['ends_at'] as DateTime).toUtc(),
        usesPerAccount = r['uses_per_account'] as int,
        isPublic = r['is_public'] as bool,
        firstOrderOnly = r['first_order_only'] as bool,
        rule = r['rule_text'] as String,
        inWallet = r['origin'] != null,
        walletUses = (r['uses'] as int?) ?? 0,
        walletExpiresAt = (r['wallet_expires_at'] as DateTime?)?.toUtc(),
        participants = {
          for (final p in (r['participants'] as List? ?? const [])) p as String,
          // Restrição por tipo ou produto sem nenhum café que atenda: ninguém participa.
          if (r['restricted'] == true && (r['participants'] as List? ?? const []).isEmpty) '__none__',
        },
        sizes = {for (final s in (r['sizes'] as List? ?? const [])) s as String};

  final String id, code, kind, rule;
  final int valueCents, usesPerAccount, walletUses;
  final int? minCents;
  final DateTime startsAt, endsAt;
  final DateTime? walletExpiresAt;
  final bool isPublic, firstOrderOnly, inWallet;
  final Set<String> participants;

  /// 025: tamanhos que participam (vazio = todos).
  final Set<String> sizes;

  bool get restricted => participants.isNotEmpty || sizes.isNotEmpty;

  /// Boas-vindas vencem pela carteira (30 dias); os outros pela data do cupom.
  DateTime get expiresAt => walletExpiresAt ?? endsAt;
}

/// Validação, revalidação, tentativas, reserva e consumo dos cupons (022-A research R4–R7).
abstract final class CouponService {
  static const maxAttempts = 10;
  static const attemptWindow = Duration(hours: 1);
  static const lockTime = Duration(minutes: 15);

  static const _select = '''
    SELECT c.id, c.code, c.kind, (c.value * 100)::int AS value_cents, (c.min_products_total * 100)::int AS min_cents,
           c.starts_at, c.ends_at, c.uses_per_account, c.is_public, c.first_order_only, c.rule_text,
           ac.origin, ac.uses, ac.expires_at AS wallet_expires_at,
           (EXISTS (SELECT 1 FROM coupon_products cp WHERE cp.coupon_id = c.id)
              OR EXISTS (SELECT 1 FROM coupon_categories cc WHERE cc.coupon_id = c.id)) AS restricted,
           ARRAY(SELECT p.id FROM products p
                  WHERE (EXISTS (SELECT 1 FROM coupon_products cp WHERE cp.coupon_id = c.id)
                         OR EXISTS (SELECT 1 FROM coupon_categories cc WHERE cc.coupon_id = c.id))
                    AND (NOT EXISTS (SELECT 1 FROM coupon_products cp WHERE cp.coupon_id = c.id)
                         OR p.id IN (SELECT product_id FROM coupon_products WHERE coupon_id = c.id))
                    AND (NOT EXISTS (SELECT 1 FROM coupon_categories cc WHERE cc.coupon_id = c.id)
                         OR p.category_id IN (SELECT category_id FROM coupon_categories WHERE coupon_id = c.id))
                  ORDER BY p.id) AS participants,
           ARRAY(SELECT size_code FROM coupon_sizes cs WHERE cs.coupon_id = c.id ORDER BY size_code) AS sizes
      FROM coupons c LEFT JOIN account_coupons ac ON ac.coupon_id = c.id AND ac.user_id = @user''';

  /// Cupom pelo código (busca exata). De outra conta (privado e fora da carteira) = não existe.
  static Future<CouponRow?> byCode(QueryFn q, String userId, String code) =>
      _one(q, '$_select WHERE c.code = @code', {'user': userId, 'code': code});

  static Future<CouponRow?> byId(QueryFn q, String userId, String id) =>
      _one(q, '$_select WHERE c.id = @id', {'user': userId, 'id': id});

  static Future<CouponRow?> _one(QueryFn q, String sql, Map<String, Object?> p) async {
    final r = await q(sql, p);
    if (r.isEmpty) return null;
    final row = CouponRow(r.first.toColumnMap());
    return row.isPublic || row.inWallet ? row : null;
  }

  /// O motivo da recusa (o `code` da FR-007) ou `null` se o cupom vale para estas linhas.
  static Future<String?> check(QueryFn q, String userId, CouponRow c, List<PricedLine> lines, DateTime now) async {
    if (now.isBefore(c.startsAt)) return 'coupon_not_started';
    if (now.isAfter(c.expiresAt)) return 'coupon_expired';
    if (c.walletUses >= c.usesPerAccount) return 'coupon_already_used';
    if (c.firstOrderOnly) {
      final r = await q('''
        SELECT 1 FROM orders WHERE user_id = @user AND status <> ALL(@unpaid) LIMIT 1''',
          {'user': userId, 'unpaid': const ['awaiting_payment', 'not_paid']});
      if (r.isNotEmpty) return 'coupon_already_used';
    }
    if (c.restricted && CouponPricing.base(lines, c.participants, c.sizes) == 0) return 'coupon_no_products';
    final subtotal = lines.fold<int>(0, (sum, l) => sum + l.totalCents);
    if (c.minCents != null && subtotal < c.minCents!) return 'coupon_min_not_met';
    return null;
  }

  /// Mensagens da FR-007.
  static String message(String code, CouponRow? c) => switch (code) {
        'coupon_not_started' => 'Este cupom vale a partir de ${_day(c!.startsAt)}.',
        'coupon_expired' => 'Este cupom expirou.',
        'coupon_already_used' => 'Você já usou este cupom.',
        'coupon_no_products' => 'Nenhum café do carrinho participa deste cupom.',
        'coupon_min_not_met' => 'Este cupom vale para pedidos a partir de R\$ ${brl(c!.minCents!)}.',
        _ => 'Cupom não encontrado.',
      };

  static Response rejection(String code, CouponRow? c) => apiError(422, code, message(code, c));

  /// Aviso `coupon_removed` (R6): "O cupom CAFE10 saiu: o pedido ficou abaixo de R$ 20,00."
  static String removedMessage(String code, CouponRow c) => 'O cupom ${c.code} saiu: ${switch (code) {
        'coupon_min_not_met' => 'o pedido ficou abaixo de R\$ ${brl(c.minCents!)}.',
        'coupon_no_products' => 'nenhum café do carrinho participa dele.',
        'coupon_expired' => 'ele expirou.',
        'coupon_already_used' => 'ele já foi usado.',
        _ => 'ele não vale mais.',
      }}';

  /// Desconto do cupom sobre o resumo (sem gravar nada).
  static PriceSummary priced(CouponRow c, List<PricedLine> lines, PriceSummary s) => s.withCoupon(
      c.code,
      CouponPricing.discount(
        kind: c.kind,
        valueCents: c.valueCents,
        baseCents: CouponPricing.base(lines, c.participants, c.sizes),
        subtotalCents: s.subtotalCents,
        feeCents: s.feeCents,
      ));

  /// Revalidação de toda resposta `Cart` (R6): o cupom que deixou de valer sai do carrinho com o
  /// aviso. Devolve o resumo com o desconto, o aviso e o cupom que ficou.
  static Future<({PriceSummary summary, Map<String, String>? notice, CouponRow? coupon})> revalidate(
    QueryFn q,
    String userId,
    List<PricedLine> lines,
    PriceSummary summary,
    DateTime now,
  ) async {
    final cart = await q('SELECT coupon_id FROM carts WHERE user_id = @user', {'user': userId});
    final id = cart.isEmpty ? null : cart.first[0] as String?;
    if (id == null) return (summary: summary, notice: null, coupon: null);
    final c = await byId(q, userId, id);
    final reason = c == null ? 'coupon_not_found' : await check(q, userId, c, lines, now);
    if (reason == null) return (summary: priced(c!, lines, summary), notice: null, coupon: c);
    await q('UPDATE carts SET coupon_id = NULL WHERE user_id = @user', {'user': userId});
    return (
      summary: summary,
      notice: c == null ? null : {'code': 'coupon_removed', 'message': removedMessage(reason, c)},
      coupon: null,
    );
  }

  // ---------------------------------------------------------------- tentativas (R5)

  /// Segundos de bloqueio que faltam, ou `null`: 10 códigos inválidos em 1 h → 15 min.
  static Future<int?> lockedFor(QueryFn q, String userId, DateTime now) async {
    final r = await q('''
      SELECT count(*)::int, max(created_at) FROM coupon_attempts
       WHERE user_id = @user AND created_at > @since''', {'user': userId, 'since': now.subtract(attemptWindow)});
    if ((r.first[0] as int) < maxAttempts) return null;
    final until = (r.first[1] as DateTime).toUtc().add(lockTime);
    final left = until.difference(now).inSeconds;
    return left > 0 ? left : null;
  }

  static Future<void> recordAttempt(QueryFn q, String userId, DateTime now) async {
    await q('DELETE FROM coupon_attempts WHERE user_id = @user AND created_at < @old',
        {'user': userId, 'old': now.subtract(const Duration(hours: 24))});
    await q('INSERT INTO coupon_attempts (user_id, created_at) VALUES (@user, @now)', {'user': userId, 'now': now});
  }

  // ------------------------------------------------------ reserva e consumo (R6, R7)

  /// Outro pedido ainda esperando pagamento com o mesmo cupom (R7) → `true` (`coupon_already_used`).
  /// Trava a linha da carteira até o fim da transação da criação.
  static Future<bool> reservedElsewhere(QueryFn q, String userId, CouponRow c) async {
    final r = await q('''
      SELECT ac.reserved_order_id, o.status FROM account_coupons ac
        LEFT JOIN orders o ON o.id = ac.reserved_order_id
       WHERE ac.user_id = @user AND ac.coupon_id = @coupon FOR UPDATE OF ac''', {'user': userId, 'coupon': c.id});
    return r.isNotEmpty && r.first[0] != null && r.first[1] == 'awaiting_payment';
  }

  /// Reserva o cupom para o pedido recém-criado (mesma transação).
  static Future<void> reserve(QueryFn q, String userId, CouponRow c, String orderId) async {
    await q('''
      UPDATE account_coupons SET status = 'reserved', reserved_order_id = @order
       WHERE user_id = @user AND coupon_id = @coupon''', {'user': userId, 'coupon': c.id, 'order': orderId});
  }

  /// Pagamento aprovado: o cupom vira usado e sai do carrinho.
  static Future<void> consume(QueryFn q, String orderId, DateTime now) async {
    // 009 (022 SC-004): trava o carrinho ANTES da carteira, na mesma ordem da criação do pedido
    // (carrinho → cupom). Na ordem contrária, dois pedidos simultâneos com o mesmo cupom davam
    // deadlock no Postgres (40P01) e o segundo pedido respondia 500.
    await q('''
      SELECT 1 FROM carts c JOIN orders o ON o.user_id = c.user_id
       WHERE o.id = @order FOR UPDATE OF c''', {'order': orderId});
    final r = await q('''
      UPDATE account_coupons ac
         SET uses = ac.uses + 1,
             status = CASE WHEN ac.uses + 1 >= c.uses_per_account THEN 'used' ELSE 'available' END,
             reserved_order_id = NULL, used_order_id = @order, used_at = @now
        FROM coupons c
       WHERE c.id = ac.coupon_id AND ac.reserved_order_id = @order
      RETURNING ac.user_id, ac.coupon_id''', {'order': orderId, 'now': now});
    for (final row in r) {
      await q('UPDATE carts SET coupon_id = NULL WHERE user_id = @user AND coupon_id = @coupon',
          {'user': row[0], 'coupon': row[1]});
    }
  }

  /// Recusado, estornado, expirado ou cancelado: o cupom volta a ficar disponível.
  static Future<void> release(QueryFn q, String orderId) => q('''
      UPDATE account_coupons SET status = 'available', reserved_order_id = NULL
       WHERE reserved_order_id = @order''', {'order': orderId});

  /// 016 A-1: pedido pago e cancelado devolve o cupom usado à carteira, se ainda estiver no prazo.
  static Future<void> restore(QueryFn q, String orderId, DateTime now) => q('''
      UPDATE account_coupons
         SET uses = GREATEST(uses - 1, 0), used_order_id = NULL, used_at = NULL,
             status = CASE WHEN expires_at IS NULL OR expires_at > @now THEN 'available' ELSE status END
       WHERE used_order_id = @order''', {'order': orderId, 'now': now});

  /// Cupom de boas-vindas (R8), na mesma transação que cria a conta.
  static Future<void> welcome(QueryFn q, String userId, DateTime now) => q('''
      INSERT INTO account_coupons (user_id, coupon_id, origin, status, expires_at, created_at)
      SELECT @user, id, 'welcome', 'available', @expires, @now FROM coupons WHERE code = 'BEMVINDO10'
      ON CONFLICT DO NOTHING''', {'user': userId, 'expires': now.add(const Duration(days: 30)), 'now': now});

  static String brl(int cents) => '${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')}';

  /// DD/MM em Palmas (UTC−3).
  static String _day(DateTime utc) {
    final local = utc.subtract(const Duration(hours: 3));
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}';
  }
}
