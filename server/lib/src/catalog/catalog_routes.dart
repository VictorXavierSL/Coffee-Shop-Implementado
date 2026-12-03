import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/responses.dart';
import '../validation/validator.dart';

/// `GET /categories`, `GET /products`, `GET /products/{id}`, `GET /promotions`.
class CatalogRoutes {
  CatalogRoutes(this.ctx);
  final AppContext ctx;

  static const _productSelect = '''
    SELECT p.id, p.name, p.subtitle, p.description, p.category_id, p.rating::text AS rating,
           p.review_count, p.image_url, p.features, p.is_available,
           (SELECT json_agg(json_build_object('code', s.code, 'cents', (s.price * 100)::int)
                            ORDER BY array_position(ARRAY['S','M','L'], s.code))
              FROM product_sizes s WHERE s.product_id = p.id) AS sizes
      FROM products p''';

  Future<Response> categories(Request request) async {
    final r = await ctx.db.query('SELECT id, name FROM categories ORDER BY position, id');
    return jsonOk({
      'items': [for (final row in r) {'id': row[0], 'name': row[1]}],
    });
  }

  Future<Response> promotions(Request request) async {
    final r = await ctx.db.query('SELECT id, tag, title, image_url FROM promotions ORDER BY position, id');
    return jsonOk({
      'items': [
        for (final row in r) {'id': row[0], 'tag': row[1], 'title': row[2], 'imageUrl': row[3]},
      ],
    });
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
       WHERE (CAST(@cat AS TEXT) IS NULL OR p.category_id = @cat)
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
    final r = await ctx.db.query('$_productSelect WHERE p.id = @id', {'id': id});
    if (r.isEmpty) return apiError(404, 'product_not_found', 'Produto não encontrado.');
    return jsonOk(_product(r.first.toColumnMap()));
  }

  Map<String, Object?> _product(Map<String, dynamic> p) => {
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
            {'code': (s as Map)['code'], 'price': (s['cents'] as num) / 100},
        ],
        'features': List<String>.from(p['features'] as List),
        'isAvailable': p['is_available'],
      };
}
