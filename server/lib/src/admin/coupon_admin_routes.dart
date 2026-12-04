import 'package:postgres/postgres.dart' show Sql, TxSession;
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../coupons/coupon_pricing.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../orders/order_routes.dart' show QueryFn;
import '../validation/validator.dart';
import 'admin_text.dart';
import 'audit_log.dart';
import 'menu_admin_routes.dart';

/// Promoções e cupons pelo Painel de ADM (025 US2): compatibilidade por **tipo, tamanho e produto**
/// combinadas por "e" (R3); cupom já usado fica travado (R4): só encurtar o fim e mudar o texto.
class CouponAdminRoutes {
  CouponAdminRoutes(this.ctx);
  final AppContext ctx;

  static QueryFn _txq(TxSession tx) => (sql, [params = const {}]) => tx.execute(Sql.named(sql), parameters: params);

  // ---------------------------------------------------------------- cupons

  static const _couponSql = '''
    SELECT c.id, c.code, c.kind, c.value::float8 AS value, c.min_products_total::float8 AS min_products_total, c.starts_at, c.ends_at, c.uses_per_account,
           c.is_public, c.first_order_only, c.rule_text,
           ARRAY(SELECT category_id FROM coupon_categories WHERE coupon_id = c.id ORDER BY category_id) AS categories,
           ARRAY(SELECT size_code FROM coupon_sizes WHERE coupon_id = c.id ORDER BY size_code) AS sizes,
           ARRAY(SELECT product_id FROM coupon_products WHERE coupon_id = c.id ORDER BY product_id) AS products,
           COALESCE((SELECT sum(uses)::int FROM account_coupons ac WHERE ac.coupon_id = c.id), 0) AS uses,
           COALESCE((SELECT sum(o.discount)::float8 FROM orders o
                      JOIN account_coupons ac ON ac.used_order_id = o.id AND ac.coupon_id = c.id), 0)::float8 AS discount_total
      FROM coupons c''';

  static Map<String, Object?> couponJson(Map<String, dynamic> r) => {
        'id': r['id'],
        'code': r['code'],
        'kind': r['kind'],
        'value': (r['value'] as num).toDouble(),
        'minProductsTotal': (r['min_products_total'] as num?)?.toDouble(),
        'startsAt': utc(r['starts_at'] as DateTime),
        'endsAt': utc(r['ends_at'] as DateTime),
        'usesPerAccount': r['uses_per_account'],
        'isPublic': r['is_public'],
        'firstOrderOnly': r['first_order_only'],
        'rule': r['rule_text'],
        'compatibility': {'categories': r['categories'], 'sizes': r['sizes'], 'products': r['products']},
        'uses': r['uses'],
        'discountTotal': (r['discount_total'] as num).toDouble(),
        'locked': (r['uses'] as int) > 0,
      };

  Future<Map<String, Object?>?> _coupon(QueryFn q, String id) async {
    final r = await q('$_couponSql WHERE c.id = @id', {'id': id});
    return r.isEmpty ? null : couponJson(r.first.toColumnMap());
  }

  Future<Response> coupons(Request request) async {
    final r = await ctx.db.query('$_couponSql ORDER BY c.starts_at DESC, c.id');
    return jsonOk({
      'items': [for (final row in r) couponJson(row.toColumnMap())],
    });
  }

  Future<Response> coupon(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _couponNotFound();
    final c = await _coupon((sql, [p = const {}]) => ctx.db.query(sql, p), id);
    return c == null ? _couponNotFound() : jsonOk(c);
  }

  static DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v)?.toUtc() : null;

  /// `POST /admin/coupons` e `PUT /admin/coupons/{id}`.
  Future<Response> saveCoupon(Request request, [String? id]) async {
    if (id != null && Validator.pathId(id).isNotEmpty) return _couponNotFound();
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final b = parsed.json!;
    final create = id == null;
    final code = b.containsKey('code') ? CouponCode.normalize(b['code']) : null;
    final compat = b['compatibility'];
    List<String>? list(String key) {
      if (compat is! Map || !compat.containsKey(key)) return null;
      final v = compat[key];
      return v is List && v.every((e) => e is String) ? v.cast<String>().toSet().toList() : const ['\u0000'];
    }

    final categories = list('categories'), sizes = list('sizes'), products = list('products');
    final problems = [
      if ((create || b.containsKey('code')) && code == null) Validator.field('code', 'format'),
      if (create || b.containsKey('kind'))
        if (!const {'percent', 'fixed'}.contains(b['kind'])) Validator.field('kind', 'enum'),
      if (create || b.containsKey('value'))
        if (AdminText.cents(b['value'], min: 1) == null ||
            (b['kind'] == 'percent' && (b['value'] as num) > 100))
          Validator.field('value', 'range'),
      if (b['minProductsTotal'] != null && AdminText.cents(b['minProductsTotal'], min: 1) == null)
        Validator.field('minProductsTotal', 'range'),
      if ((create || b.containsKey('startsAt')) && _date(b['startsAt']) == null) Validator.field('startsAt', 'format'),
      if ((create || b.containsKey('endsAt')) && _date(b['endsAt']) == null) Validator.field('endsAt', 'format'),
      if (b.containsKey('usesPerAccount') &&
          (b['usesPerAccount'] is! int || (b['usesPerAccount'] as int) < 1 || (b['usesPerAccount'] as int) > 100))
        Validator.field('usesPerAccount', 'range'),
      for (final flag in const ['isPublic', 'firstOrderOnly'])
        if (b.containsKey(flag) && b[flag] is! bool) Validator.field(flag, 'format'),
      ...AdminText.check(b['rule'], 'rule', 1, 200, required: create),
      if (categories != null && categories.any((c) => Validator.pathId(c).isNotEmpty))
        Validator.field('compatibility.categories', 'format'),
      if (sizes != null && sizes.any((s) => !MenuAdminRoutes.sizeCodes.contains(s)))
        Validator.field('compatibility.sizes', 'enum'),
      if (products != null && products.any((p) => Validator.pathId(p).isNotEmpty))
        Validator.field('compatibility.products', 'format'),
    ];
    if (problems.isNotEmpty) return validationError(problems);

    final outcome = await ctx.db.transaction<Object>((tx) async {
      final q = _txq(tx);
      Map<String, Object?>? before;
      final targetId = id ?? MenuAdminRoutes.newId('cp');
      if (!create) {
        before = await _coupon(q, id);
        if (before == null) return 'not_found';
      }
      final startsAt = _date(b['startsAt']) ?? DateTime.parse(before!['startsAt'] as String);
      final endsAt = _date(b['endsAt']) ?? DateTime.parse(before!['endsAt'] as String);
      if (!endsAt.isAfter(startsAt)) return 'dates';
      // R4: cupom usado só aceita encurtar o fim e mudar o texto.
      if (before != null && before['locked'] == true) {
        final changes = {
          for (final k in b.keys)
            if (!const {'endsAt', 'rule'}.contains(k)) k,
        };
        final oldEnd = DateTime.parse(before['endsAt'] as String);
        if (changes.isNotEmpty || endsAt.isAfter(oldEnd)) return 'locked';
      }
      if (code != null) {
        final taken = await q('SELECT 1 FROM coupons WHERE code = @code AND id <> @id', {'code': code, 'id': targetId});
        if (taken.isNotEmpty) return 'taken';
      }
      Future<bool> allExist(String table, List<String>? ids) async {
        if (ids == null || ids.isEmpty) return true;
        final r = await q('SELECT count(*)::int FROM $table WHERE id = ANY(@ids)', {'ids': ids});
        return r.first[0] == ids.length;
      }

      if (!await allExist('categories', categories) || !await allExist('products', products)) return 'compat';
      final kind = (b['kind'] as String?) ?? before?['kind'] as String;
      final value = b.containsKey('value')
          ? AdminText.cents(b['value'], min: 1)!
          : ((before!['value'] as double) * 100).round();
      final minTotal = b.containsKey('minProductsTotal')
          ? (b['minProductsTotal'] == null ? null : AdminText.cents(b['minProductsTotal'], min: 1))
          : before == null || before['minProductsTotal'] == null
              ? null
              : ((before['minProductsTotal'] as double) * 100).round();
      final params = {
        'id': targetId,
        'code': code ?? before?['code'],
        'kind': kind,
        'value': MenuAdminRoutes.numeric(value),
        'min': minTotal == null ? null : MenuAdminRoutes.numeric(minTotal),
        'starts': startsAt,
        'ends': endsAt,
        'uses': (b['usesPerAccount'] as int?) ?? before?['usesPerAccount'] ?? 1,
        'public': (b['isPublic'] as bool?) ?? before?['isPublic'] ?? true,
        'first': (b['firstOrderOnly'] as bool?) ?? before?['firstOrderOnly'] ?? false,
        'rule': b['rule'] is String ? AdminText.clean(b['rule'] as String) : before?['rule'],
      };
      if (create) {
        await q('''
          INSERT INTO coupons (id, code, kind, value, min_products_total, starts_at, ends_at, uses_per_account,
                               is_public, first_order_only, rule_text)
          VALUES (@id, @code, @kind, @value, @min, @starts, @ends, @uses, @public, @first, @rule)''', params);
      } else {
        await q('''
          UPDATE coupons SET code = @code, kind = @kind, value = @value, min_products_total = @min,
                 starts_at = @starts, ends_at = @ends, uses_per_account = @uses, is_public = @public,
                 first_order_only = @first, rule_text = @rule
           WHERE id = @id''', params);
      }
      Future<void> replace(String table, String column, List<String>? values) async {
        if (values == null) return;
        await q('DELETE FROM $table WHERE coupon_id = @id', {'id': targetId});
        for (final v in values) {
          await q('INSERT INTO $table (coupon_id, $column) VALUES (@id, @v) ON CONFLICT DO NOTHING', {'id': targetId, 'v': v});
        }
      }

      await replace('coupon_categories', 'category_id', categories);
      await replace('coupon_sizes', 'size_code', sizes);
      await replace('coupon_products', 'product_id', products);
      final after = (await _coupon(q, targetId))!;
      await AuditLog.record(q,
          adminId: request.userId,
          action: create ? 'coupon.create' : 'coupon.update',
          targetType: 'coupon',
          targetId: targetId,
          before: before,
          after: after,
          now: ctx.now());
      return after;
    });
    return switch (outcome) {
      'not_found' => _couponNotFound(),
      'dates' => validationError([Validator.field('endsAt', 'after_start')]),
      'locked' => apiError(409, 'coupon_locked',
          'Este cupom já foi usado. Só dá para encurtar a validade ou mudar o texto da regra.'),
      'taken' => apiError(409, 'coupon_code_taken', 'Já existe um cupom com esse código.'),
      'compat' => validationError([Validator.field('compatibility', 'not_found')]),
      final Map<String, Object?> c => create ? jsonCreated(c) : jsonOk(c),
      _ => _couponNotFound(),
    };
  }

  // ---------------------------------------------------------------- promoções

  static const _promotionSql = '''
    SELECT id, tag, title, image_url, position, rule_text, starts_at, ends_at, coupon_id FROM promotions''';

  static Map<String, Object?> promotionJson(List<dynamic> r) => {
        'id': r[0],
        'tag': r[1],
        'title': r[2],
        'imageUrl': r[3],
        'position': r[4],
        'rule': r[5],
        'startsAt': r[6] == null ? null : utc(r[6] as DateTime),
        'endsAt': r[7] == null ? null : utc(r[7] as DateTime),
        'couponId': r[8],
      };

  Future<Response> promotions(Request request) async {
    final r = await ctx.db.query('$_promotionSql ORDER BY position, id');
    return jsonOk({
      'items': [for (final row in r) promotionJson(row)],
    });
  }

  Future<Response> savePromotion(Request request, [String? id]) async {
    if (id != null && Validator.pathId(id).isNotEmpty) return _promotionNotFound();
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final b = parsed.json!;
    final create = id == null;
    final problems = [
      ...AdminText.check(b['title'], 'title', 1, 60, required: create),
      ...AdminText.check(b['tag'], 'tag', 1, 20, required: false),
      ...AdminText.check(b['rule'], 'rule', 0, 200, required: false),
      if (b.containsKey('startsAt') && b['startsAt'] != null && _date(b['startsAt']) == null)
        Validator.field('startsAt', 'format'),
      if (b.containsKey('endsAt') && b['endsAt'] != null && _date(b['endsAt']) == null)
        Validator.field('endsAt', 'format'),
      if (b['couponId'] != null && (b['couponId'] is! String || Validator.pathId(b['couponId'] as String).isNotEmpty))
        Validator.field('couponId', 'format'),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    final outcome = await ctx.db.transaction<Object>((tx) async {
      final q = _txq(tx);
      final targetId = id ?? MenuAdminRoutes.newId('promo');
      Map<String, Object?>? before;
      if (!create) {
        final old = await q('$_promotionSql WHERE id = @id', {'id': id});
        if (old.isEmpty) return 'not_found';
        before = promotionJson(old.first);
      }
      if (b['couponId'] is String) {
        final c = await q('SELECT 1 FROM coupons WHERE id = @id', {'id': b['couponId']});
        if (c.isEmpty) return 'coupon';
      }
      final starts = b.containsKey('startsAt') ? _date(b['startsAt']) : _date(before?['startsAt']);
      final ends = b.containsKey('endsAt') ? _date(b['endsAt']) : _date(before?['endsAt']);
      if (starts != null && ends != null && !ends.isAfter(starts)) return 'dates';
      final params = {
        'id': targetId,
        'tag': b['tag'] is String ? AdminText.clean(b['tag'] as String) : before?['tag'] ?? 'Promo',
        'title': b['title'] is String ? AdminText.clean(b['title'] as String) : before?['title'],
        'rule': b['rule'] is String ? AdminText.clean(b['rule'] as String) : before?['rule'],
        'starts': starts,
        'ends': ends,
        'coupon': b.containsKey('couponId') ? b['couponId'] : before?['couponId'],
      };
      if (create) {
        await q('''
          INSERT INTO promotions (id, tag, title, position, rule_text, starts_at, ends_at, coupon_id)
          VALUES (@id, @tag, @title, (SELECT COALESCE(max(position), -1) + 1 FROM promotions), @rule, @starts, @ends,
                  @coupon)''', params);
      } else {
        await q('''
          UPDATE promotions SET tag = @tag, title = @title, rule_text = @rule, starts_at = @starts, ends_at = @ends,
                 coupon_id = @coupon WHERE id = @id''', params);
      }
      final after = promotionJson((await q('$_promotionSql WHERE id = @id', {'id': targetId})).first);
      await AuditLog.record(q,
          adminId: request.userId,
          action: create ? 'promotion.create' : 'promotion.update',
          targetType: 'promotion',
          targetId: targetId,
          before: before,
          after: after,
          now: ctx.now());
      return after;
    });
    return switch (outcome) {
      'not_found' => _promotionNotFound(),
      'coupon' => validationError([Validator.field('couponId', 'not_found')]),
      'dates' => validationError([Validator.field('endsAt', 'after_start')]),
      final Map<String, Object?> p => create ? jsonCreated(p) : jsonOk(p),
      _ => _promotionNotFound(),
    };
  }

  static Response _couponNotFound() => apiError(404, 'coupon_not_found', 'Cupom não encontrado.');
  static Response _promotionNotFound() => apiError(404, 'not_found', 'Promoção não encontrada.');
}
