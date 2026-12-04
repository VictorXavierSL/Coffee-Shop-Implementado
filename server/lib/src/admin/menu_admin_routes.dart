import 'dart:typed_data';

import 'package:postgres/postgres.dart' show Sql, TxSession, Type, TypedValue;
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../auth/session_service.dart';
import '../avatars/avatar_routes.dart';
import '../catalog/search_text.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../orders/order_routes.dart' show QueryFn;
import '../validation/validator.dart';
import 'admin_text.dart';
import 'audit_log.dart';

/// Cardápio pelo Painel de ADM (025 US1, contrato 1.6.0): produtos com tamanhos (preço e custo),
/// situação (ativo, indisponível, arquivado), foto, categorias e adicionais. Toda escrita vai ao
/// registro de ações com o antes e o depois. O papel ADM já foi conferido pelo `requireAdmin`.
class MenuAdminRoutes {
  MenuAdminRoutes(this.ctx);
  final AppContext ctx;

  static const statuses = {'active', 'unavailable', 'archived'};
  static const sizeCodes = ['S', 'M', 'L'];
  static const profileKeys = ['bitterness', 'sweetness', 'acidity', 'body'];

  QueryFn get _q => (sql, [params = const {}]) => ctx.db.query(sql, params);

  static String newId(String prefix) =>
      '${prefix}_${SessionService.randomToken(10).toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '')}';

  static TypedValue numeric(int cents) => TypedValue(Type.numeric, (cents / 100).toStringAsFixed(2));

  // ---------------------------------------------------------------- produtos

  static const _productSql = '''
    SELECT p.id, p.category_id, p.name, p.subtitle, p.description, p.image_url, p.status, p.position,
           p.bean_id, p.bitterness::text AS bitterness, p.sweetness::text AS sweetness, p.acidity::text AS acidity,
           p.body::text AS body, p.has_milk,
           (SELECT json_agg(json_build_object('code', s.code, 'price', s.price, 'cost', s.cost, 'ml', s.ml)
                            ORDER BY array_position(ARRAY['S','M','L'], s.code))
              FROM product_sizes s WHERE s.product_id = p.id) AS sizes,
           ARRAY(SELECT pe.extra_id FROM product_extras pe WHERE pe.product_id = p.id ORDER BY pe.extra_id) AS extras,
           EXISTS (SELECT 1 FROM order_items oi WHERE oi.product_id = p.id) AS sold
      FROM products p''';

  static Map<String, Object?> productJson(Map<String, dynamic> r) => {
        'id': r['id'],
        'categoryId': r['category_id'],
        'name': r['name'],
        'subtitle': r['subtitle'],
        'description': r['description'],
        'imageUrl': r['image_url'],
        'status': r['status'],
        'sizes': [
          for (final s in (r['sizes'] as List? ?? const []).cast<Map>())
            {
              'code': s['code'],
              'price': (s['price'] as num).toDouble(),
              'cost': (s['cost'] as num).toDouble(),
              'ml': s['ml'],
              // Aviso "Este tamanho dá prejuízo." (FR-002).
              'loss': (s['cost'] as num) > (s['price'] as num),
            },
        ],
        'extras': r['extras'],
        'sold': r['sold'],
        // 025 FR-002: grão, índices de sabor e leite.
        'beanId': r['bean_id'],
        'profile': profileKeys.every((k) => r[k] == null)
            ? null
            : {
                for (final k in profileKeys) k: r[k] == null ? null : double.parse(r[k] as String),
              },
        'hasMilk': r['has_milk'] == true,
      };

  Future<Map<String, Object?>?> _product(QueryFn q, String id) async {
    final r = await q('$_productSql WHERE p.id = @id', {'id': id});
    return r.isEmpty ? null : productJson(r.first.toColumnMap());
  }

  /// `GET /admin/beans` — grãos para o formulário do produto (FR-002).
  Future<Response> beans(Request request) async {
    final r = await ctx.db.query('SELECT id, name, origin, roast, illustration FROM beans ORDER BY name');
    return jsonOk({
      'items': [
        for (final b in r) {'id': b[0], 'name': b[1], 'origin': b[2], 'roast': b[3], 'illustration': b[4]},
      ],
    });
  }

  /// `GET /admin/products?status=` — todos, com o arquivado (o cliente não o vê).
  Future<Response> products(Request request) async {
    final status = request.url.queryParameters['status'];
    if (status != null && !statuses.contains(status)) return validationError([Validator.field('status', 'enum')]);
    final r = await ctx.db.query('''
      $_productSql WHERE (CAST(@status AS TEXT) IS NULL OR p.status = @status)
       ORDER BY p.position, p.id''', {'status': status});
    return jsonOk({
      'items': [for (final row in r) productJson(row.toColumnMap())],
    });
  }

  Future<Response> product(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _productNotFound();
    final p = await _product(_q, id);
    return p == null ? _productNotFound() : jsonOk(p);
  }

  /// Corpo de produto: nome, subtítulo, descrição, categoria, situação, tamanhos e adicionais.
  Future<(Map<String, dynamic>?, Response?)> _productBody(Request request, {required bool create}) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return (null, parsed.error);
    final b = parsed.json!;
    final problems = <Map<String, String>>[
      ...AdminText.check(b['name'], 'name', 1, 60, required: create),
      ...AdminText.check(b['subtitle'], 'subtitle', 0, 80, required: false),
      ...AdminText.check(b['description'], 'description', 0, 600, required: false),
      if (b.containsKey('status') && !statuses.contains(b['status'])) Validator.field('status', 'enum'),
      if (create || b.containsKey('categoryId'))
        if (b['categoryId'] is! String || Validator.pathId(b['categoryId'] as String).isNotEmpty)
          Validator.field('categoryId', 'required'),
      if (create || b.containsKey('sizes')) ..._sizes(b['sizes']),
      if (b.containsKey('extras') &&
          (b['extras'] is! List || (b['extras'] as List).any((e) => e is! String || Validator.pathId(e).isNotEmpty)))
        Validator.field('extras', 'format'),
      if (b.containsKey('beanId') && b['beanId'] != null && (b['beanId'] is! String || Validator.pathId(b['beanId'] as String).isNotEmpty))
        Validator.field('beanId', 'format'),
      if (b.containsKey('profile')) ..._profile(b['profile']),
      if (b.containsKey('hasMilk') && b['hasMilk'] is! bool) Validator.field('hasMilk', 'format'),
    ];
    if (problems.isNotEmpty) return (null, validationError(problems));
    if (b['categoryId'] is String) {
      final cat = await ctx.db.query('SELECT 1 FROM categories WHERE id = @id', {'id': b['categoryId']});
      if (cat.isEmpty) return (null, validationError([Validator.field('categoryId', 'not_found')]));
    }
    if (b['beanId'] is String) {
      final bean = await ctx.db.query('SELECT 1 FROM beans WHERE id = @id', {'id': b['beanId']});
      if (bean.isEmpty) return (null, validationError([Validator.field('beanId', 'not_found')]));
    }
    return (b, null);
  }

  /// Tamanhos `[{code, price, cost, ml}]`: ao menos um, sem repetir; preço > 0, custo ≥ 0.
  static List<Map<String, String>> _sizes(Object? value) {
    if (value is! List || value.isEmpty || value.length > 3) return [Validator.field('sizes', 'format')];
    final seen = <String>{};
    final problems = <Map<String, String>>[];
    for (var i = 0; i < value.length; i++) {
      final s = value[i];
      if (s is! Map || !sizeCodes.contains(s['code']) || !seen.add(s['code'] as String)) {
        problems.add(Validator.field('sizes[$i].code', 'enum'));
        continue;
      }
      if (AdminText.cents(s['price'], min: 1) == null) problems.add(Validator.field('sizes[$i].price', 'range'));
      if (AdminText.cents(s['cost'], min: 0) == null) problems.add(Validator.field('sizes[$i].cost', 'range'));
      final ml = s['ml'];
      if (ml != null && (ml is! int || ml < 30 || ml > 1000)) problems.add(Validator.field('sizes[$i].ml', 'range'));
    }
    return problems;
  }

  /// Índices de sabor: nulo (sem índices) ou os quatro, de 0 a 5 em meios pontos.
  static List<Map<String, String>> _profile(Object? value) {
    if (value == null) return const [];
    if (value is! Map) return [Validator.field('profile', 'format')];
    return [
      for (final k in profileKeys)
        if (value[k] is! num || (value[k] as num) < 0 || (value[k] as num) > 5 || ((value[k] as num) * 2) % 1 != 0)
          Validator.field('profile.$k', 'range'),
    ];
  }

  /// Grão, índices e leite, quando vieram no corpo.
  Future<void> _writeTaste(QueryFn q, String id, Map<String, dynamic> b) async {
    if (b.containsKey('beanId')) await q('UPDATE products SET bean_id = @bean WHERE id = @id', {'id': id, 'bean': b['beanId']});
    if (b.containsKey('hasMilk')) await q('UPDATE products SET has_milk = @milk WHERE id = @id', {'id': id, 'milk': b['hasMilk']});
    if (b.containsKey('profile')) {
      final p = b['profile'] as Map?;
      TypedValue? n(String k) => p == null ? null : TypedValue(Type.numeric, (p[k] as num).toStringAsFixed(1));
      await q('UPDATE products SET bitterness = @b, sweetness = @s, acidity = @a, body = @y WHERE id = @id',
          {'id': id, 'b': n('bitterness'), 's': n('sweetness'), 'a': n('acidity'), 'y': n('body')});
    }
  }

  Future<void> _writeSizes(QueryFn q, String id, List sizes) async {
    await q('DELETE FROM product_sizes WHERE product_id = @id', {'id': id});
    for (final s in sizes.cast<Map>()) {
      final code = s['code'] as String;
      await q('INSERT INTO product_sizes (product_id, code, price, cost, ml) VALUES (@id, @code, @price, @cost, @ml)', {
        'id': id,
        'code': code,
        'price': numeric(AdminText.cents(s['price'], min: 1)!),
        'cost': numeric(AdminText.cents(s['cost'], min: 0)!),
        'ml': s['ml'] ?? const {'S': 150, 'M': 250, 'L': 350}[code],
      });
    }
  }

  Future<void> _writeExtras(QueryFn q, String id, List extras) async {
    await q('DELETE FROM product_extras WHERE product_id = @id', {'id': id});
    for (final e in extras.cast<String>().toSet()) {
      await q('''
        INSERT INTO product_extras (product_id, extra_id)
        SELECT @p, id FROM extras WHERE id = @e''', {'p': id, 'e': e});
    }
  }

  /// `POST /admin/products`.
  Future<Response> createProduct(Request request) async {
    final (b, error) = await _productBody(request, create: true);
    if (error != null) return error;
    final id = newId('p');
    final status = (b!['status'] as String?) ?? 'active';
    final after = await ctx.db.transaction<Map<String, Object?>>((tx) async {
      final q = _txq(tx);
      final name = AdminText.clean(b['name'] as String);
      final subtitle = AdminText.clean((b['subtitle'] as String?) ?? '');
      final description = AdminText.clean((b['description'] as String?) ?? '');
      await q('''
        INSERT INTO products (id, category_id, name, subtitle, description, features, is_available, status, position,
                              search_name, search_text)
        VALUES (@id, @cat, @name, @sub, @desc, '{}', @available, @status,
                (SELECT COALESCE(max(position), -1) + 1 FROM products), @sname, @stext)''', {
        'id': id,
        'cat': b['categoryId'],
        'name': name,
        'sub': subtitle,
        'desc': description,
        'available': status == 'active',
        'status': status,
        'sname': SearchText.normalize(name),
        'stext': SearchText.normalize('$name $subtitle $description'),
      });
      await _writeSizes(q, id, b['sizes'] as List);
      if (b['extras'] is List) await _writeExtras(q, id, b['extras'] as List);
      await _writeTaste(q, id, b);
      final p = (await _product(q, id))!;
      await AuditLog.record(q,
          adminId: request.userId, action: 'product.create', targetType: 'product', targetId: id, after: p, now: ctx.now());
      return p;
    });
    return jsonCreated(after);
  }

  /// `PUT /admin/products/{id}` — o preço vale para os pedidos novos (R2).
  Future<Response> updateProduct(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _productNotFound();
    final (b, error) = await _productBody(request, create: false);
    if (error != null) return error;
    final result = await ctx.db.transaction<Map<String, Object?>?>((tx) async {
      final q = _txq(tx);
      final before = await _product(q, id);
      if (before == null) return null;
      final name = b!['name'] is String ? AdminText.clean(b['name'] as String) : before['name'] as String;
      final subtitle = b['subtitle'] is String ? AdminText.clean(b['subtitle'] as String) : before['subtitle'] as String;
      final description =
          b['description'] is String ? AdminText.clean(b['description'] as String) : before['description'] as String;
      final status = (b['status'] as String?) ?? before['status'] as String;
      await q('''
        UPDATE products SET name = @name, subtitle = @sub, description = @desc, status = @status,
               is_available = @available, category_id = COALESCE(@cat, category_id),
               search_name = @sname, search_text = @stext
         WHERE id = @id''', {
        'id': id,
        'name': name,
        'sub': subtitle,
        'desc': description,
        'status': status,
        'available': status == 'active',
        'cat': b['categoryId'],
        'sname': SearchText.normalize(name),
        'stext': SearchText.normalize('$name $subtitle $description'),
      });
      if (b['sizes'] is List) await _writeSizes(q, id, b['sizes'] as List);
      if (b['extras'] is List) await _writeExtras(q, id, b['extras'] as List);
      await _writeTaste(q, id, b);
      final after = (await _product(q, id))!;
      await AuditLog.record(q,
          adminId: request.userId,
          action: status == 'archived' && before['status'] != 'archived' ? 'product.archive' : 'product.update',
          targetType: 'product',
          targetId: id,
          before: before,
          after: after,
          now: ctx.now());
      return after;
    });
    return result == null ? _productNotFound() : jsonOk(result);
  }

  /// `DELETE /admin/products/{id}` — só quem nunca foi vendido (R1); senão `409 product_sold`.
  Future<Response> deleteProduct(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _productNotFound();
    final outcome = await ctx.db.transaction<String>((tx) async {
      final q = _txq(tx);
      final before = await _product(q, id);
      if (before == null) return 'not_found';
      if (before['sold'] == true) return 'sold';
      for (final t in const ['favorites', 'cart_lines', 'product_reviews', 'coupon_products', 'product_extras']) {
        await q('DELETE FROM $t WHERE product_id = @id', {'id': id});
      }
      await q('DELETE FROM products WHERE id = @id', {'id': id});
      await AuditLog.record(q,
          adminId: request.userId, action: 'product.delete', targetType: 'product', targetId: id, before: before,
          now: ctx.now());
      return 'ok';
    });
    return switch (outcome) {
      'not_found' => _productNotFound(),
      'sold' => apiError(409, 'product_sold', 'Este café já foi vendido. Arquive em vez de excluir.'),
      _ => noContent(),
    };
  }

  /// `PUT /admin/products/{id}/image` — bytes JPG ou PNG até 5 MB (mesma regra da foto de perfil).
  Future<Response> uploadImage(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _productNotFound();
    final declared = request.contentLength;
    if (declared != null && declared > AvatarRoutes.maxBytes) return _tooLarge();
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in request.read()) {
      bytes.add(chunk);
      if (bytes.length > AvatarRoutes.maxBytes) return _tooLarge();
    }
    final data = bytes.takeBytes();
    final type = AvatarRoutes.sniff(data);
    if (type == null) return apiError(415, 'unsupported_media_type', 'Envie uma foto JPG ou PNG.');
    final imageId = SessionService.randomToken(18);
    final url = '/v1/product-images/$imageId';
    final ok = await ctx.db.transaction<bool>((tx) async {
      final q = _txq(tx);
      final before = await q('SELECT image_url FROM products WHERE id = @id', {'id': id});
      if (before.isEmpty) return false;
      await q('DELETE FROM product_images WHERE product_id = @id', {'id': id});
      await q('''
        INSERT INTO product_images (id, product_id, content_type, data, created_at)
        VALUES (@img, @id, @type, @data, @now)''',
          {'img': imageId, 'id': id, 'type': type, 'data': data, 'now': ctx.now().toUtc()});
      await q('UPDATE products SET image_url = @url WHERE id = @id', {'url': url, 'id': id});
      await AuditLog.record(q,
          adminId: request.userId,
          action: 'product.image',
          targetType: 'product',
          targetId: id,
          before: {'imageUrl': before.first[0]},
          after: {'imageUrl': url},
          now: ctx.now());
      return true;
    });
    return ok ? jsonOk({'imageUrl': url}) : _productNotFound();
  }

  /// `GET /product-images/{id}` — público, como a foto de perfil.
  Future<Response> image(Request request, String id) async {
    if (!Validator.avatarId.hasMatch(id)) return apiError(404, 'not_found', 'Foto não encontrada.');
    final rows = await ctx.db.query('SELECT content_type, data FROM product_images WHERE id = @id', {'id': id});
    if (rows.isEmpty) return apiError(404, 'not_found', 'Foto não encontrada.');
    return Response.ok(rows.first[1] as List<int>, headers: {
      'content-type': rows.first[0] as String,
      'x-content-type-options': 'nosniff',
      'cache-control': 'public, max-age=86400',
      'content-security-policy': "default-src 'none'",
    });
  }

  // ---------------------------------------------------------------- categorias

  Future<Response> categories(Request request) async {
    final r = await ctx.db.query('''
      SELECT c.id, c.name, c.position, (SELECT count(*)::int FROM products p WHERE p.category_id = c.id) AS products
        FROM categories c ORDER BY c.position, c.id''');
    return jsonOk({
      'items': [
        for (final row in r) {'id': row[0], 'name': row[1], 'position': row[2], 'products': row[3]},
      ],
    });
  }

  Future<Response> saveCategory(Request request, [String? id]) async {
    if (id != null && Validator.pathId(id).isNotEmpty) return _categoryNotFound();
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final b = parsed.json!;
    final problems = [
      ...AdminText.check(b['name'], 'name', 1, 30, required: true),
      if (b.containsKey('position') && (b['position'] is! int || (b['position'] as int) < 0))
        Validator.field('position', 'range'),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    final name = AdminText.clean(b['name'] as String);
    final outcome = await ctx.db.transaction<Object>((tx) async {
      final q = _txq(tx);
      final taken = await q('SELECT 1 FROM categories WHERE lower(name) = lower(@name) AND id <> COALESCE(@id, \'\')',
          {'name': name, 'id': id});
      if (taken.isNotEmpty) return 'taken';
      Map<String, Object?>? before;
      final targetId = id ?? newId('c');
      if (id != null) {
        final old = await q('SELECT name, position FROM categories WHERE id = @id', {'id': id});
        if (old.isEmpty) return 'not_found';
        before = {'name': old.first[0], 'position': old.first[1]};
        await q('UPDATE categories SET name = @name, position = COALESCE(@pos, position) WHERE id = @id',
            {'id': id, 'name': name, 'pos': b['position']});
      } else {
        await q('''
          INSERT INTO categories (id, name, position)
          VALUES (@id, @name, COALESCE(@pos, (SELECT COALESCE(max(position), -1) + 1 FROM categories)))''',
            {'id': targetId, 'name': name, 'pos': b['position']});
      }
      final row = await q('SELECT id, name, position FROM categories WHERE id = @id', {'id': targetId});
      final after = {'id': row.first[0], 'name': row.first[1], 'position': row.first[2]};
      await AuditLog.record(q,
          adminId: request.userId,
          action: id == null ? 'category.create' : 'category.update',
          targetType: 'category',
          targetId: targetId,
          before: before,
          after: after,
          now: ctx.now());
      return after;
    });
    return switch (outcome) {
      'taken' => apiError(409, 'category_name_taken', 'Já existe uma categoria com esse nome.'),
      'not_found' => _categoryNotFound(),
      final Map<String, Object?> c => id == null ? jsonCreated(c) : jsonOk(c),
      _ => _categoryNotFound(),
    };
  }

  // ---------------------------------------------------------------- adicionais

  static Map<String, Object?> extraJson(List<dynamic> r) => {
        'id': r[0],
        'name': r[1],
        'price': (r[2] as num).toDouble(),
        'cost': (r[3] as num).toDouble(),
        'maxQuantity': r[4],
        'isAvailable': r[5],
        'loss': (r[3] as num) > (r[2] as num),
      };

  static const _extraSql = 'SELECT id, name, price::float8, cost::float8, max_quantity, is_available FROM extras';

  Future<Response> extras(Request request) async {
    final r = await ctx.db.query('$_extraSql ORDER BY position, id');
    return jsonOk({
      'items': [for (final row in r) extraJson(row)],
    });
  }

  Future<Response> saveExtra(Request request, [String? id]) async {
    if (id != null && Validator.pathId(id).isNotEmpty) return _extraNotFound();
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final b = parsed.json!;
    final create = id == null;
    final problems = [
      ...AdminText.check(b['name'], 'name', 1, 40, required: create),
      if (create || b.containsKey('price'))
        if (AdminText.cents(b['price'], min: 1) == null) Validator.field('price', 'range'),
      if (create || b.containsKey('cost'))
        if (AdminText.cents(b['cost'], min: 0) == null) Validator.field('cost', 'range'),
      if (b.containsKey('maxQuantity') &&
          (b['maxQuantity'] is! int || (b['maxQuantity'] as int) < 1 || (b['maxQuantity'] as int) > 5))
        Validator.field('maxQuantity', 'range'),
      if (b.containsKey('isAvailable') && b['isAvailable'] is! bool) Validator.field('isAvailable', 'format'),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    final outcome = await ctx.db.transaction<Map<String, Object?>?>((tx) async {
      final q = _txq(tx);
      final targetId = id ?? newId('x');
      Map<String, Object?>? before;
      if (!create) {
        final old = await q('$_extraSql WHERE id = @id', {'id': id});
        if (old.isEmpty) return null;
        before = extraJson(old.first);
      }
      final name = b['name'] is String ? AdminText.clean(b['name'] as String) : before?['name'] as String;
      final price = b.containsKey('price') ? AdminText.cents(b['price'], min: 1)! : ((before!['price'] as double) * 100).round();
      final cost = b.containsKey('cost') ? AdminText.cents(b['cost'], min: 0)! : ((before!['cost'] as double) * 100).round();
      final max = (b['maxQuantity'] as int?) ?? (before?['maxQuantity'] as int?) ?? 3;
      final available = (b['isAvailable'] as bool?) ?? (before?['isAvailable'] as bool?) ?? true;
      if (create) {
        await q('''
          INSERT INTO extras (id, name, short_singular, short_plural, price, cost, max_quantity, is_available, position)
          VALUES (@id, @name, @name, @name, @price, @cost, @max, @available,
                  (SELECT COALESCE(max(position), -1) + 1 FROM extras))''', {
          'id': targetId,
          'name': name,
          'price': numeric(price),
          'cost': numeric(cost),
          'max': max,
          'available': available,
        });
      } else {
        await q('''
          UPDATE extras SET name = @name, price = @price, cost = @cost, max_quantity = @max, is_available = @available
           WHERE id = @id''', {
          'id': targetId,
          'name': name,
          'price': numeric(price),
          'cost': numeric(cost),
          'max': max,
          'available': available,
        });
      }
      final after = extraJson((await q('$_extraSql WHERE id = @id', {'id': targetId})).first);
      await AuditLog.record(q,
          adminId: request.userId,
          action: create ? 'extra.create' : 'extra.update',
          targetType: 'extra',
          targetId: targetId,
          before: before,
          after: after,
          now: ctx.now());
      return after;
    });
    if (outcome == null) return _extraNotFound();
    return create ? jsonCreated(outcome) : jsonOk(outcome);
  }

  // ---------------------------------------------------------------- comum

  static QueryFn _txq(TxSession tx) => (sql, [params = const {}]) => tx.execute(Sql.named(sql), parameters: params);

  static Response _productNotFound() => apiError(404, 'product_not_found', 'Produto não encontrado.');
  static Response _categoryNotFound() => apiError(404, 'not_found', 'Categoria não encontrada.');
  static Response _extraNotFound() => apiError(404, 'not_found', 'Adicional não encontrado.');
  static Response _tooLarge() => apiError(413, 'payload_too_large', 'A foto passa de 5 MB. Escolha outra.');
}
