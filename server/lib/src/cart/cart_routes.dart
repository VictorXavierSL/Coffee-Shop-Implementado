import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../validation/validator.dart';
import 'cart_service.dart';
import 'customization.dart';
import 'customization_store.dart';
import '../payments/card_brand.dart';
import '../payments/card_vault.dart';

/// Carrinho no servidor, por conta (007 D-A): `GET /me/cart` e `/me/cart/items`.
/// Só o carrinho do próprio token; linha de outro carrinho → `404 cart_line_not_found` (R10).
class CartRoutes {
  CartRoutes(this.ctx);
  final AppContext ctx;

  Future<Result> _q(String sql, [Map<String, Object?> params = const {}]) => ctx.db.query(sql, params);

  Future<Response> get(Request request) async {
    final delivery = request.url.queryParameters['deliveryType'];
    if (delivery != null && !Validator.deliveryTypes.contains(delivery)) {
      return validationError([Validator.field('deliveryType', 'enum')]);
    }
    return jsonOk(await CartService.cartJson(_q, request.userId, deliveryType: delivery ?? 'deliver', now: ctx.now().toUtc()));
  }

  Future<Response> add(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final problems = [...Validator.cartItem(body), ...Customization.shape(body['customization'])];
    if (problems.isNotEmpty) return validationError(problems);
    final productId = body['productId'] as String;
    final size = body['size'] as String;
    final quantity = body['quantity'] as int;

    final product = await _product(productId, size);
    if (product.error != null) return product.error!;
    final custom = Customization.validate(body['customization'] as Map?, product.options!);
    if (custom.value == null) return _invalidCustomization(custom.problems);
    final customization = custom.value!;

    final userId = request.userId;
    final now = ctx.now().toUtc();
    final failure = await ctx.db.transaction<Response?>((tx) async {
      Future<Result> q(String sql, [Map<String, Object?> p = const {}]) => tx.execute(Sql.named(sql), parameters: p);
      await CartService.lock(tx, userId, now);
      final key = CartService.mergeKey(productId, size, customization);
      final same = await q('SELECT id, quantity FROM cart_lines WHERE user_id = @user AND merge_key = @key',
          {'user': userId, 'key': key});
      if (same.isNotEmpty) {
        final total = (same.first[1] as int) + quantity;
        if (total > CartService.maxQuantity) return _quantityLimit();
        await q('UPDATE cart_lines SET quantity = @qty WHERE id = @id', {'qty': total, 'id': same.first[0]});
        return null;
      }
      final count = await q('SELECT count(*)::int FROM cart_lines WHERE user_id = @user', {'user': userId});
      if ((count.first[0] as int) >= CartService.maxLines) {
        return apiError(422, 'cart_full', 'Seu carrinho já tem ${CartService.maxLines} itens diferentes.');
      }
      await q('''
        INSERT INTO cart_lines (id, user_id, product_id, size, quantity, merge_key, position, created_at, customization)
        VALUES ('cl_' || nextval('cart_line_seq'), @user, @product, @size, @qty, @key, nextval('cart_line_seq'), @now, @custom)''',
          {
            'user': userId,
            'product': productId,
            'size': size,
            'qty': quantity,
            'key': key,
            'now': now,
            'custom': TypedValue(Type.jsonb, customization.toJson()),
          });
      return null;
    });
    return failure ?? jsonOk(await CartService.cartJson(_q, userId, now: ctx.now().toUtc()));
  }

  /// `PUT /me/cart/items/{lineId}` (023): edita tamanho, quantidade e personalização. Se a linha
  /// ficar igual a outra, as duas viram uma só com a soma (até 20).
  Future<Response> edit(Request request, String lineId) async {
    final idProblems = Validator.pathId(lineId);
    if (idProblems.isNotEmpty) return validationError(idProblems);
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final size = body['size'];
    final problems = [
      if (size is! String || !Validator.sizes.contains(size)) Validator.field('size', size == null ? 'required' : 'enum'),
      ...Validator.quantity(body['quantity']),
      if (body['customization'] == null) Validator.field('customization', 'required'),
      ...Customization.shape(body['customization']),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    final quantity = body['quantity'] as int;
    final userId = request.userId;

    final line = await _q('SELECT product_id FROM cart_lines WHERE id = @id AND user_id = @user',
        {'id': lineId, 'user': userId});
    if (line.isEmpty) return _lineNotFound();
    final productId = line.first[0] as String;
    final product = await _product(productId, size as String);
    if (product.error != null) return product.error!;
    final custom = Customization.validate(body['customization'] as Map, product.options!);
    if (custom.value == null) return _invalidCustomization(custom.problems);
    final key = CartService.mergeKey(productId, size, custom.value!);

    final now = ctx.now().toUtc();
    final failure = await ctx.db.transaction<Response?>((tx) async {
      Future<Result> q(String sql, [Map<String, Object?> p = const {}]) => tx.execute(Sql.named(sql), parameters: p);
      await CartService.lock(tx, userId, now);
      final mine = await q('SELECT 1 FROM cart_lines WHERE id = @id AND user_id = @user', {'id': lineId, 'user': userId});
      if (mine.isEmpty) return _lineNotFound();
      final same = await q('SELECT id, quantity FROM cart_lines WHERE user_id = @user AND merge_key = @key AND id <> @id',
          {'user': userId, 'key': key, 'id': lineId});
      if (same.isNotEmpty) {
        final total = (same.first[1] as int) + quantity;
        if (total > CartService.maxQuantity) return _quantityLimit();
        await q('UPDATE cart_lines SET quantity = @qty WHERE id = @id', {'qty': total, 'id': same.first[0]});
        await q('DELETE FROM cart_lines WHERE id = @id', {'id': lineId});
        return null;
      }
      await q('''
        UPDATE cart_lines SET size = @size, quantity = @qty, customization = @custom, merge_key = @key
         WHERE id = @id''', {
        'size': size,
        'qty': quantity,
        'custom': TypedValue(Type.jsonb, custom.value!.toJson()),
        'key': key,
        'id': lineId,
      });
      return null;
    });
    return failure ?? jsonOk(await CartService.cartJson(_q, userId, now: ctx.now().toUtc()));
  }

  /// Produto existente, disponível e com o tamanho pedido, já com as opções de personalização.
  Future<({Response? error, ProductOptions? options})> _product(String productId, String size) async {
    final product = await _q('''
      SELECT p.name, p.is_available, s.code FROM products p
        LEFT JOIN product_sizes s ON s.product_id = p.id AND s.code = @size
       WHERE p.id = @id''', {'id': productId, 'size': size});
    if (product.isEmpty) return (error: apiError(404, 'product_not_found', 'Produto não encontrado.'), options: null);
    if (product.first[2] == null) return (error: apiError(422, 'invalid_size', 'Tamanho indisponível.'), options: null);
    if (product.first[1] != true) {
      return (
        error: apiError(422, 'product_unavailable', '${product.first[0]} está indisponível no momento.'),
        options: null,
      );
    }
    return (error: null, options: await CustomizationStore.forProduct(_q, productId));
  }

  static Response _invalidCustomization(List<Map<String, String>> fields) => apiError(
      422, 'invalid_customization', 'Essa personalização não está disponível para este café.',
      details: {'fields': fields});

  Future<Response> update(Request request, String lineId) async {
    final idProblems = Validator.pathId(lineId);
    if (idProblems.isNotEmpty) return validationError(idProblems);
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final problems = Validator.quantity(parsed.json!['quantity']);
    if (problems.isNotEmpty) return validationError(problems);
    final r = await _q('UPDATE cart_lines SET quantity = @qty WHERE id = @id AND user_id = @user RETURNING id',
        {'qty': parsed.json!['quantity'], 'id': lineId, 'user': request.userId});
    if (r.isEmpty) return _lineNotFound();
    await _touch(request.userId);
    return jsonOk(await CartService.cartJson(_q, request.userId, now: ctx.now().toUtc()));
  }

  /// Idempotente: linha ausente também devolve `200` com o carrinho.
  Future<Response> remove(Request request, String lineId) async {
    final idProblems = Validator.pathId(lineId);
    if (idProblems.isNotEmpty) return validationError(idProblems);
    await _q('DELETE FROM cart_lines WHERE id = @id AND user_id = @user', {'id': lineId, 'user': request.userId});
    return jsonOk(await CartService.cartJson(_q, request.userId, now: ctx.now().toUtc()));
  }

  Future<void> _touch(String userId) =>
      _q('UPDATE carts SET updated_at = @now WHERE user_id = @user', {'now': ctx.now().toUtc(), 'user': userId});

  static Response _lineNotFound() => apiError(404, 'cart_line_not_found', 'Este item não está mais no carrinho.');

  static Response _quantityLimit() =>
      apiError(422, 'quantity_limit', 'Cada item pode ter no máximo ${CartService.maxQuantity} unidades.');
}

/// `GET /me/cards` (007): cartões salvos da conta, só mascarados (o cadastro é da 011-A).
class CardRoutes {
  CardRoutes(this.ctx, {this.vault = const SimulatedCardVault()});
  final AppContext ctx;
  final CardVault vault;

  static const limit = 5;

  /// `POST /me/cards` (011-A): formato → validade → limite → repetido. Só o mascarado é gravado;
  /// o número e o código de segurança são descartados (nunca vão a banco, resposta ou log).
  Future<Response> create(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final checked = CardBrand.check(parsed.json!, ctx.now());
    if (checked.card == null) return validationError(checked.problems);
    final card = checked.card!;
    final userId = request.userId;
    final now = ctx.now().toUtc();
    final result = await ctx.db.transaction<Object>((tx) async {
      Future<Result> q(String sql, [Map<String, Object?> p = const {}]) => tx.execute(Sql.named(sql), parameters: p);
      // Trava a conta: limite e repetido sem corrida entre dois cadastros ao mesmo tempo.
      await q('SELECT 1 FROM users WHERE id = @user FOR UPDATE', {'user': userId});
      final count = await q('SELECT count(*)::int FROM saved_cards WHERE user_id = @user', {'user': userId});
      if ((count.first[0] as int) >= limit) {
        return apiError(422, 'card_limit', 'Você já tem $limit cartões. Remova um para adicionar outro.');
      }
      final same = await q('''
        SELECT 1 FROM saved_cards
         WHERE user_id = @user AND brand = @brand AND last4 = @last4 AND expiry_month = @month AND expiry_year = @year''',
          {'user': userId, 'brand': card.brand, 'last4': card.last4, 'month': card.month, 'year': card.year});
      if (same.isNotEmpty) return apiError(409, 'card_duplicate', 'Este cartão já está cadastrado.');
      final r = await q('''
        INSERT INTO saved_cards (id, user_id, brand, last4, holder_name, expiry_month, expiry_year, created_at)
        VALUES ('card_' || nextval('saved_card_seq'), @user, @brand, @last4, @holder, @month, @year, @now)
        RETURNING id''', {
        'user': userId,
        'brand': card.brand,
        'last4': card.last4,
        'holder': card.holder,
        'month': card.month,
        'year': card.year,
        'now': now,
      });
      return r.first[0] as String;
    });
    if (result is Response) return result;
    return jsonCreated({
      'id': result,
      'brand': card.brand,
      'last4': card.last4,
      'holderName': card.holder,
      'expiryMonth': card.month,
      'expiryYear': card.year,
    });
  }

  /// `DELETE /me/cards/{id}` (011-B): só do dono; outro dono ou inexistente → 404 (mesma resposta).
  Future<Response> remove(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return apiError(404, 'card_not_found', 'Cartão não encontrado.');
    final r = await ctx.db.query('DELETE FROM saved_cards WHERE id = @id AND user_id = @user RETURNING id',
        {'id': id, 'user': request.userId});
    if (r.isEmpty) return apiError(404, 'card_not_found', 'Cartão não encontrado.');
    return Response(204);
  }

  Future<Response> list(Request request) async {
    final r = await ctx.db.query('''
      SELECT id, brand, last4, holder_name, expiry_month, expiry_year FROM saved_cards
       WHERE user_id = @user ORDER BY created_at, id''', {'user': request.userId});
    return jsonOk({
      'items': [
        for (final row in r)
          {
            'id': row[0],
            'brand': row[1],
            'last4': row[2],
            'holderName': row[3],
            'expiryMonth': row[4],
            'expiryYear': row[5],
          },
      ],
      'limit': limit,
    });
  }
}
