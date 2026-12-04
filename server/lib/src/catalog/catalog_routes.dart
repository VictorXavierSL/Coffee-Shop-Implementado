import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../cart/customization_store.dart';
import '../http/auth.dart';
import '../http/responses.dart';
import '../validation/validator.dart';
import 'recommender.dart';
import 'review_routes.dart';
import 'search_text.dart';

/// Catálogo: `GET /categories`, `/products`, `/products/{id}`, `/promotions` (1.0.0) e a onda 3
/// (1.2.0): avaliações, favoritos e indicação do dia (006); busca e mais pedidos (031).
class CatalogRoutes {
  CatalogRoutes(this.ctx);
  final AppContext ctx;

  /// Produto 1.2.0 numa consulta só: grão, índices, ml e nota calculada das avaliações (006 R2).
  static const _productSelect = '''
    SELECT p.id, p.name, p.subtitle, p.description, p.category_id, p.image_url, p.features, p.is_available,
           p.bitterness::text AS bitterness, p.sweetness::text AS sweetness,
           p.acidity::text AS acidity, p.body::text AS body,
           b.id AS bean_id, b.name AS bean_name, b.origin AS bean_origin, b.roast AS bean_roast,
           b.illustration AS bean_illustration,
           COALESCE(r.average, 0)::text AS rating, COALESCE(r.total, 0)::int AS review_count,
           (SELECT json_agg(json_build_object('code', s.code, 'cents', (s.price * 100)::int, 'ml', s.ml)
                            ORDER BY array_position(ARRAY['S','M','L'], s.code))
              FROM product_sizes s WHERE s.product_id = p.id) AS sizes
      FROM products p
      LEFT JOIN beans b ON b.id = p.bean_id
      LEFT JOIN (SELECT product_id, round(avg(rating)::numeric, 1) AS average, count(*) AS total
                   FROM product_reviews WHERE status = 'visible' GROUP BY product_id) r ON r.product_id = p.id''';

  Future<Response> categories(Request request) async {
    final r = await ctx.db.query('SELECT id, name FROM categories ORDER BY position, id');
    return jsonOk({
      'items': [for (final row in r) {'id': row[0], 'name': row[1]}],
    });
  }

  /// 1.3.0 (022-A R9): só as ativas, em ordem de destaque, cada uma com o cupom e se já está salvo.
  Future<Response> promotions(Request request) async {
    final r = await ctx.db.query('''
      SELECT p.id, p.tag, p.title, p.image_url, p.rule_text, p.starts_at, p.ends_at, c.code,
             EXISTS (SELECT 1 FROM coupon_products cp WHERE cp.coupon_id = c.id) AS has_products,
             EXISTS (SELECT 1 FROM account_coupons ac WHERE ac.coupon_id = c.id AND ac.user_id = @user) AS saved
        FROM promotions p JOIN coupons c ON c.id = p.coupon_id
       WHERE p.starts_at <= @now AND p.ends_at > @now
       ORDER BY p.position, p.id''', {'user': request.userId, 'now': ctx.now().toUtc()});
    return jsonOk({
      'items': [
        for (final row in r)
          {
            'id': row[0],
            'tag': row[1],
            'title': row[2],
            'imageUrl': row[3],
            'rule': row[4],
            'startsAt': utc(row[5] as DateTime),
            'endsAt': utc(row[6] as DateTime),
            'couponCode': row[7],
            'hasProducts': row[8],
            'isSaved': row[9],
          },
      ],
    });
  }

  /// Cafés da promoção (022-A): os participantes do cupom; sem lista, todos os disponíveis.
  Future<Response> promotionProducts(Request request, String id) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    final promo = await ctx.db.query('''
      SELECT coupon_id FROM promotions WHERE id = @id AND starts_at <= @now AND ends_at > @now''',
        {'id': id, 'now': ctx.now().toUtc()});
    if (promo.isEmpty) return apiError(404, 'promotion_not_found', 'Esta promoção não está mais valendo.');
    final r = await ctx.db.query('''
      $_productSelect
       WHERE p.is_available
         AND (NOT EXISTS (SELECT 1 FROM coupon_products cp WHERE cp.coupon_id = @coupon)
              OR p.id IN (SELECT product_id FROM coupon_products WHERE coupon_id = @coupon))
       ORDER BY p.position, p.id''', {'coupon': promo.first[0]});
    return jsonOk({'items': [for (final row in r) _product(row.toColumnMap())]});
  }

  Future<Response> products(Request request) async {
    final query = request.url.queryParameters;
    final problems = Validator.productQuery(query);
    if (problems.isNotEmpty) return validationError(problems);
    final categoryId = query['categoryId'];
    final rawQ = query['q'];
    final q = rawQ == null ? '' : Validator.stripControl(rawQ).trim();
    final r = await ctx.db.query('''
      $_productSelect
       WHERE p.status <> 'archived' AND (CAST(@cat AS TEXT) IS NULL OR p.category_id = @cat)
         AND (@q = '' OR p.name ILIKE @like ESCAPE '\\' OR p.subtitle ILIKE @like ESCAPE '\\')
       ORDER BY p.position, p.id''', {
      'cat': categoryId,
      'q': q,
      'like': '%${Validator.escapeLike(q)}%',
    });
    return jsonOk({'items': [for (final row in r) _product(row.toColumnMap())]});
  }

  Future<Response> product(Request request, String id) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    final p = await _findProduct(id);
    if (p == null) return _productNotFound();
    // 023: opções de personalização só no detalhe.
    final options = await CustomizationStore.forProduct((sql, [params = const {}]) => ctx.db.query(sql, params), id);
    // 019: o cliente pode avaliar? e a avaliação dele (mesmo oculta pela moderação).
    final mine = await ReviewRoutes.productState((sql, [params = const {}]) => ctx.db.query(sql, params), id, request.userId);
    return jsonOk({...p, 'customization': options?.toJson(), ...mine});
  }

  Future<Map<String, Object?>?> _findProduct(String id) async {
    final r = await ctx.db.query('$_productSelect WHERE p.id = @id', {'id': id});
    return r.isEmpty ? null : _product(r.first.toColumnMap());
  }

  static Response _productNotFound() => apiError(404, 'product_not_found', 'Produto não encontrado.');

  // ------------------------------------------------------- avaliações (006)

  Future<Response> reviews(Request request, String id) async {
    final query = request.url.queryParameters;
    final problems = [
      ...Validator.pathId(id),
      ..._intParam(query, 'limit', 1, 20),
      ..._intParam(query, 'offset', 0, 10000),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    final exists = await ctx.db.query('SELECT 1 FROM products WHERE id = @id', {'id': id});
    if (exists.isEmpty) return _productNotFound();
    final limit = int.parse(query['limit'] ?? '5');
    final offset = int.parse(query['offset'] ?? '0');
    final summary = await ctx.db.query('''
      SELECT COALESCE(round(avg(rating)::numeric, 1), 0)::text, count(*)::int
        FROM product_reviews WHERE product_id = @id AND status = 'visible' ''', {'id': id});
    final total = summary.first[1] as int;
    final rows = await ctx.db.query('''
      SELECT r.id, COALESCE(u.name, 'Cliente'), r.rating, r.comment, r.created_at,
             EXISTS (SELECT 1 FROM orders o JOIN order_items i ON i.order_id = o.id
                      WHERE o.user_id = r.user_id AND i.product_id = r.product_id
                        AND o.status IN ('delivered', 'completed', 'picked_up')) AS verified,
             r.featured
        FROM product_reviews r LEFT JOIN users u ON u.id = r.user_id
       WHERE r.product_id = @id AND r.status = 'visible'
       ORDER BY r.featured DESC, r.created_at DESC, r.id
       LIMIT @limit OFFSET @offset''', {'id': id, 'limit': limit, 'offset': offset});
    final next = offset + rows.length;
    return jsonOk({
      'average': double.parse(summary.first[0] as String),
      'total': total,
      'items': [
        for (final row in rows)
          {
            'id': row[0],
            'authorName': shortName(row[1] as String),
            'rating': row[2],
            'comment': row[3],
            'createdAt': (row[4] as DateTime).toUtc().toIso8601String(),
            // 1.4.0 (019): selo "Comprou este café".
            'verifiedPurchase': row[5] as bool,
            // 1.6.0 (026): "Em destaque" no topo da lista.
            'featured': row[6] as bool,
          },
      ],
      'nextOffset': rows.isNotEmpty && next < total ? next : null,
    });
  }

  /// "Carla Mendes" → "Carla M." (LGPD: o app nunca recebe o nome completo nem o id).
  static String shortName(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length < 2) return parts.first;
    return '${parts.first} ${parts.last.substring(0, 1).toUpperCase()}.';
  }

  // -------------------------------------------------------- favoritos (006)

  Future<Response> favorites(Request request) async {
    final r = await ctx.db.query('''
      $_productSelect
      JOIN favorites f ON f.product_id = p.id AND f.user_id = @user
      ORDER BY f.created_at DESC, f.seq DESC''', {'user': request.userId});
    return jsonOk({'items': [for (final row in r) _product(row.toColumnMap())]});
  }

  Future<Response> addFavorite(Request request, String id) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    final exists = await ctx.db.query('SELECT 1 FROM products WHERE id = @id', {'id': id});
    if (exists.isEmpty) return _productNotFound();
    await ctx.db.query('''
      INSERT INTO favorites (user_id, product_id, created_at) VALUES (@user, @id, @at)
      ON CONFLICT (user_id, product_id) DO NOTHING''', {'user': request.userId, 'id': id, 'at': ctx.now().toUtc()});
    return Response(204);
  }

  Future<Response> removeFavorite(Request request, String id) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    await ctx.db.query('DELETE FROM favorites WHERE user_id = @user AND product_id = @id',
        {'user': request.userId, 'id': id});
    return Response(204);
  }

  // -------------------------------------------------- indicação do dia (006)

  Future<Response> recommendation(Request request) async {
    final user = request.userId;
    final products = await ctx.db.query('SELECT id, category_id, bean_id, is_available, position FROM products');
    final recent = await ctx.db.query('''
      SELECT oi.product_id
        FROM order_items oi
        JOIN (SELECT id, created_at FROM orders WHERE user_id = @user AND status NOT IN ('awaiting_payment', 'not_paid')
               ORDER BY created_at DESC, id DESC LIMIT 5) o
          ON o.id = oi.order_id
       ORDER BY o.created_at DESC, o.id DESC, oi.line''', {'user': user});
    final ever = await ctx.db.query('''
      SELECT DISTINCT oi.product_id FROM order_items oi JOIN orders o ON o.id = oi.order_id
       WHERE o.user_id = @user AND o.status NOT IN ('awaiting_payment', 'not_paid')''', {'user': user});
    final pick = Recommender.pick(
      products: [
        for (final row in products)
          (
            id: row[0] as String,
            categoryId: row[1] as String,
            beanId: row[2] as String?,
            available: row[3] as bool,
            position: row[4] as int,
          ),
      ],
      recentOrders: [
        for (final row in recent)
          if (row[0] case final String id) id,
      ].fold<List<String>>([], (list, id) => list.contains(id) ? list : (list..add(id))),
      everOrdered: {for (final row in ever) row[0] as String},
      sold: await _sold(),
    );
    if (pick == null) return Response(204);
    final product = (await _findProduct(pick.productId))!;
    final base = pick.basedOn == null ? null : await _findProduct(pick.basedOn!);
    return jsonOk({
      'product': product,
      'reason': base == null ? 'most_ordered' : 'your_orders',
      'basedOn': base == null ? null : {'productId': base['id'], 'name': base['name']},
      'relation': base == null ? null : pick.relation,
      'chance': ctx.config.recommendationChance,
    });
  }

  Future<Map<String, int>> _sold() async {
    final r = await ctx.db.query('SELECT oi.product_id, sum(oi.quantity)::int FROM order_items oi JOIN orders o ON o.id = oi.order_id '
        "WHERE o.status NOT IN ('awaiting_payment', 'not_paid') GROUP BY oi.product_id");
    return {for (final row in r) row[0] as String: row[1] as int};
  }

  // ------------------------------------------------------------ busca (031)

  Future<Response> search(Request request) async {
    final query = request.url.queryParameters;
    final problems = [
      ..._intParam(query, 'limit', 1, 20),
      ..._intParam(query, 'offset', 0, 10000),
    ];
    final categoryId = query['categoryId'];
    if (categoryId != null && !Validator.id.hasMatch(categoryId)) {
      problems.add(Validator.field('categoryId', 'format'));
    }
    final rawQ = query['q'];
    final cleaned = rawQ == null ? '' : SearchText.clean(rawQ);
    if (cleaned.isNotEmpty && (cleaned.length < SearchText.minLength || cleaned.length > SearchText.maxLength)) {
      problems.add(Validator.field('q', 'length'));
    }
    if (problems.isNotEmpty) return validationError(problems);

    final limit = int.parse(query['limit'] ?? '20');
    final offset = int.parse(query['offset'] ?? '0');
    final term = SearchText.normalize(cleaned);
    final escaped = Validator.escapeLike(term);
    final filter = {'cat': categoryId, 'q': term, 'like': '%$escaped%'};
    final params = {
      ...filter,
      if (term.isNotEmpty) 'prefix': '$escaped%',
      'limit': limit,
      'offset': offset,
    };
    const where = '''
       WHERE p.status <> 'archived' AND (CAST(@cat AS TEXT) IS NULL OR p.category_id = @cat)
         AND (@q = '' OR p.search_text LIKE @like ESCAPE '\\')''';
    // A ordem é escolhida pelo código (nunca pelo texto do cliente): cardápio sem termo;
    // com termo, nome que começa, nome que contém, o resto; nota; nome; id (research R3).
    final order = term.isEmpty
        ? 'ORDER BY p.position, p.id'
        : '''ORDER BY CASE WHEN p.search_name LIKE @prefix ESCAPE '\\' THEN 0
                          WHEN p.search_name LIKE @like ESCAPE '\\' THEN 1 ELSE 2 END,
                     COALESCE(r.average, 0) DESC, p.name COLLATE "C", p.id''';
    final count = await ctx.db.query('SELECT count(*)::int FROM products p $where', filter);
    final total = count.first[0] as int;
    final rows = await ctx.db.query('$_productSelect $where $order LIMIT @limit OFFSET @offset', params);
    final next = offset + rows.length;
    return jsonOk({
      'items': [for (final row in rows) _product(row.toColumnMap())],
      'total': total,
      'nextOffset': rows.isNotEmpty && next < total ? next : null,
    });
  }

  /// Até 5 cafés disponíveis mais pedidos (mesma contagem da indicação; empate pelo cardápio).
  Future<Response> popular(Request request) async {
    final rows = await ctx.db.query('''
      $_productSelect
      JOIN (SELECT oi.product_id, sum(oi.quantity) AS sold FROM order_items oi JOIN orders o ON o.id = oi.order_id
             WHERE o.status NOT IN ('awaiting_payment', 'not_paid') GROUP BY oi.product_id) s
        ON s.product_id = p.id
      WHERE p.is_available
      ORDER BY s.sold DESC, p.position, p.id
      LIMIT 5''');
    return jsonOk({'items': [for (final row in rows) _product(row.toColumnMap())]});
  }

  // ------------------------------------------------------------------ comum

  static final _digits = RegExp(r'^\d{1,5}$');

  static List<Map<String, String>> _intParam(Map<String, String> query, String name, int min, int max) {
    final raw = query[name];
    if (raw == null) return const [];
    if (!_digits.hasMatch(raw)) return [Validator.field(name, 'type')];
    final value = int.parse(raw);
    return value < min || value > max ? [Validator.field(name, 'range')] : const [];
  }

  static double? _index(Object? v) => v == null ? null : double.parse(v as String);

  Map<String, Object?> _product(Map<String, dynamic> p) {
    final profile = [p['bitterness'], p['sweetness'], p['acidity'], p['body']];
    return {
      'id': p['id'],
      'name': p['name'],
      'subtitle': p['subtitle'],
      'description': p['description'],
      'categoryId': p['category_id'],
      'rating': double.parse(p['rating'] as String),
      'reviewCount': p['review_count'],
      'imageUrl': p['image_url'],
      'sizes': [
        for (final s in (p['sizes'] as List? ?? const []))
          {'code': (s as Map)['code'], 'price': (s['cents'] as num) / 100, 'ml': s['ml']},
      ],
      'features': List<String>.from(p['features'] as List),
      'isAvailable': p['is_available'],
      'bean': p['bean_id'] == null
          ? null
          : {
              'id': p['bean_id'],
              'name': p['bean_name'],
              'origin': p['bean_origin'],
              'roast': p['bean_roast'],
              'illustration': p['bean_illustration'],
            },
      'profile': profile.every((v) => v == null)
          ? null
          : {
              'bitterness': _index(profile[0]),
              'sweetness': _index(profile[1]),
              'acidity': _index(profile[2]),
              'body': _index(profile[3]),
            },
    };
  }
}
