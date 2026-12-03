import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../validation/validator.dart';
import 'order_status.dart';
import 'pricing.dart';

/// `POST /orders/quote`, `POST /orders`, `GET /orders/{id}` e o avanço de demonstração.
class OrderRoutes {
  OrderRoutes(this.ctx);
  final AppContext ctx;

  Future<Response> quote(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final invalid = _checkBody(body, order: false);
    if (invalid != null) return invalid;
    final priced = await _price(ctx.db.query, body);
    return priced.error ?? jsonOk(priced.summary!.toJson());
  }

  Future<Response> create(Request request) async {
    final key = request.headers['idempotency-key'];
    if (key == null || !Validator.idempotencyKey.hasMatch(key)) {
      return validationError([Validator.field('Idempotency-Key', key == null ? 'required' : 'format')]);
    }
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final invalid = _checkBody(body, order: true);
    if (invalid != null) return invalid;

    final payment = body['paymentMethod'] as String;
    if (!Validator.paymentMethods.contains(payment)) {
      return apiError(422, 'invalid_payment_method', 'Forma de pagamento inválida. Use Pix, crédito ou débito.');
    }
    final delivery = body['deliveryType'] == 'deliver';
    final address = body['address'] as Map?;
    if (delivery && address == null) {
      return apiError(422, 'address_required', 'Informe o endereço de entrega.');
    }

    final userId = request.userId;
    final requestHash = sha256.convert(utf8.encode(canonicalJson(body))).toString();
    final now = ctx.now().toUtc();

    // Tudo numa transação: a trava da chave (índice único) faz a 2ª requisição simultânea esperar.
    final outcome = await ctx.db.transaction<_CreateOutcome>((tx) async {
      Future<Result> q(String sql, [Map<String, Object?> p = const {}]) =>
          tx.execute(Sql.named(sql), parameters: p);

      // Trava a chave antes de olhar: requisições simultâneas com a mesma chave ficam em fila.
      await q('SELECT pg_advisory_xact_lock(hashtext(@lock))', {'lock': '$userId|$key'});
      final previous = await q('''
        SELECT request_hash, order_id FROM idempotency_keys
         WHERE user_id = @user AND key = @key AND created_at > @since''',
          {'user': userId, 'key': key, 'since': now.subtract(const Duration(hours: 24))});
      if (previous.isNotEmpty) {
        if (previous.first[0] != requestHash) return _CreateOutcome.reused();
        return _CreateOutcome.replay(previous.first[1] as String);
      }
      // Chave vencida (mais de 24 h): sai para ser gravada de novo.
      await q('DELETE FROM idempotency_keys WHERE user_id = @user AND key = @key', {'user': userId, 'key': key});

      final priced = await _price(q, body);
      if (priced.error != null) return _CreateOutcome.failed(priced.error!);
      final summary = priced.summary!;
      final settings = await _settings(q);

      final seq = await q("SELECT nextval('order_seq')");
      final id = 'ord_${seq.first[0]}';
      await q('''
        INSERT INTO orders (id, user_id, status, delivery_type, address_title, address_line, payment_method,
                            subtotal, delivery_fee_original, delivery_fee, discount, discount_label, total,
                            estimated_minutes, courier_name, courier_phone, created_at)
        VALUES (@id, @user, 'placed', @type, @atitle, @aline, @payment,
                @subtotal, @feeOriginal, @fee, @discount, @label, @total,
                @minutes, @courierName, @courierPhone, @now)''', {
        'id': id,
        'user': userId,
        'type': body['deliveryType'],
        'atitle': delivery ? (address!['title'] as String).trim() : null,
        'aline': delivery ? (address!['line'] as String).trim() : null,
        'payment': payment,
        'subtotal': _numeric(summary.subtotalCents),
        'feeOriginal': _numeric(summary.feeOriginalCents),
        'fee': _numeric(summary.feeCents),
        'discount': _numeric(summary.discountCents),
        'label': summary.discountLabel,
        'total': _numeric(summary.totalCents),
        'minutes': OrderStatusMachine.initialMinutes(delivery: delivery),
        'courierName': delivery ? settings['courier_name'] : null,
        'courierPhone': delivery ? settings['courier_phone'] : null,
        'now': now,
      });
      for (var i = 0; i < priced.lines.length; i++) {
        final l = priced.lines[i];
        await q('''
          INSERT INTO order_items (order_id, line, product_id, name, size, quantity, unit_price)
          VALUES (@id, @line, @product, @name, @size, @qty, @price)''', {
          'id': id,
          'line': i + 1,
          'product': l.productId,
          'name': l.name,
          'size': l.size,
          'qty': l.quantity,
          'price': _numeric(l.unitCents),
        });
      }
      await q('''
        INSERT INTO idempotency_keys (user_id, key, request_hash, order_id, created_at)
        VALUES (@user, @key, @hash, @order, @now)''',
          {'user': userId, 'key': key, 'hash': requestHash, 'order': id, 'now': now});
      return _CreateOutcome.created(id);
    });

    if (outcome.error != null) return outcome.error!;
    if (outcome.reusedKey) {
      return apiError(422, 'idempotency_key_reused',
          'Esta tentativa de compra já foi usada com outro pedido. Revise o carrinho e tente de novo.');
    }
    final order = await orderJson(ctx.db.query, outcome.orderId!);
    return jsonCreated(order!, headers: outcome.replayed ? const {'idempotent-replayed': 'true'} : const {});
  }

  /// Consulta sem efeito colateral: só do dono, nunca muda o pedido.
  Future<Response> get(Request request, String id) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    final order = await orderJson(ctx.db.query, id, ownerId: request.userId);
    if (order == null) return apiError(404, 'order_not_found', 'Pedido não encontrado.');
    return jsonOk(order);
  }

  /// `POST /demo/orders/{id}/advance`: trava o pedido (`FOR UPDATE`) e revalida a transição.
  Future<Response> advance(Request request, String id) async {
    if (!ctx.config.demoMode) {
      ctx.log('${utc(DateTime.now())} demo desligado: avanço recusado');
      return demoDisabled();
    }
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    final userId = request.userId;
    // A resposta é montada dentro da transação, ainda com a trava: lida depois do commit, ela
    // poderia já mostrar o avanço de outra chamada simultânea.
    final order = await ctx.db.transaction<Map<String, Object?>?>((tx) async {
      final r = await tx.execute(
        Sql.named('SELECT status, delivery_type, estimated_minutes FROM orders '
            'WHERE id = @id AND user_id = @user FOR UPDATE'),
        parameters: {'id': id, 'user': userId},
      );
      if (r.isEmpty) return null;
      final status = r.first[0] as String;
      final delivery = r.first[1] == 'deliver';
      final next = OrderStatusMachine.next(status, delivery: delivery);
      if (next != status) {
        await tx.execute(
          Sql.named('UPDATE orders SET status = @next, estimated_minutes = @minutes WHERE id = @id'),
          parameters: {
            'id': id,
            'next': next,
            'minutes': OrderStatusMachine.nextMinutes(r.first[2] as int, next),
          },
        );
      }
      return orderJson(
          (sql, [params = const {}]) => tx.execute(Sql.named(sql), parameters: params), id);
    });
    if (order == null) return apiError(404, 'order_not_found', 'Pedido não encontrado.');
    return jsonOk(order);
  }

  // ------------------------------------------------------------------ apoio

  Response? _checkBody(Map<String, dynamic> body, {required bool order}) {
    final problems = Validator.orderBody(body, order: order);
    if (problems.isNotEmpty) return validationError(problems);
    final items = body['items'];
    if (items == null || (items as List).isEmpty) {
      return apiError(400, 'empty_cart', 'Adicione ao menos um item.');
    }
    return null;
  }

  Future<Map<String, String>> _settings(QueryFn q) async {
    final r = await q('SELECT key, value FROM settings');
    return {for (final row in r) row[0] as String: row[1] as String};
  }

  /// Calcula os valores em centavos com os preços do banco.
  Future<({Response? error, PriceSummary? summary, List<PricedLine> lines})> _price(
      QueryFn q, Map<String, dynamic> body) async {
    final items = (body['items'] as List).cast<Map>();
    final ids = items.map((i) => i['productId'] as String).toSet().toList();
    final r = await q('''
      SELECT p.id, p.name, p.is_available, s.code, (s.price * 100)::int AS cents
        FROM products p LEFT JOIN product_sizes s ON s.product_id = p.id
       WHERE p.id = ANY(@ids)''', {'ids': TypedValue(Type.textArray, ids)});
    final names = <String, String>{};
    final available = <String, bool>{};
    final prices = <String, int>{};
    for (final row in r) {
      names[row[0] as String] = row[1] as String;
      available[row[0] as String] = row[2] as bool;
      if (row[3] != null) prices['${row[0]}|${row[3]}'] = row[4] as int;
    }

    final lines = <PricedLine>[];
    for (final item in items) {
      final productId = item['productId'] as String;
      final size = item['size'] as String;
      final name = names[productId];
      if (name == null) return _fail(apiError(422, 'invalid_item', 'Item inválido no pedido.'));
      final cents = prices['$productId|$size'];
      if (cents == null) return _fail(apiError(422, 'invalid_size', 'Tamanho indisponível.'));
      if (available[productId] != true) {
        return _fail(apiError(422, 'product_unavailable', '$name está indisponível no momento.'));
      }
      lines.add(PricedLine(
        productId: productId,
        name: name,
        size: size,
        quantity: item['quantity'] as int,
        unitCents: cents,
      ));
    }
    final settings = await _settings(q);
    final summary = PriceSummary.of(
      lines,
      delivery: body['deliveryType'] == 'deliver',
      feeOriginalCents: parseCents(settings['delivery_fee_original'] ?? '0'),
      feeCents: parseCents(settings['delivery_fee'] ?? '0'),
    );
    return (error: null, summary: summary, lines: lines);
  }

  static ({Response? error, PriceSummary? summary, List<PricedLine> lines}) _fail(Response r) =>
      (error: r, summary: null, lines: const <PricedLine>[]);

  /// Pedido no formato do contrato. Com [ownerId], só se for desse cliente.
  static Future<Map<String, Object?>?> orderJson(QueryFn q, String id, {String? ownerId}) async {
    final r = await q('''
      SELECT id, user_id, status, delivery_type, address_title, address_line, payment_method,
             (subtotal * 100)::int AS subtotal, (delivery_fee_original * 100)::int AS fee_original,
             (delivery_fee * 100)::int AS fee, (discount * 100)::int AS discount, discount_label,
             (total * 100)::int AS total, estimated_minutes, courier_name, courier_phone, created_at
        FROM orders WHERE id = @id''', {'id': id});
    if (r.isEmpty) return null;
    final o = r.first.toColumnMap();
    if (ownerId != null && o['user_id'] != ownerId) return null;
    final items = await q('''
      SELECT product_id, name, size, quantity, (unit_price * 100)::int
        FROM order_items WHERE order_id = @id ORDER BY line''', {'id': id});
    return {
      'id': o['id'],
      'userId': o['user_id'],
      'status': o['status'],
      'deliveryType': o['delivery_type'],
      'address': o['address_title'] == null ? null : {'title': o['address_title'], 'line': o['address_line']},
      'paymentMethod': o['payment_method'],
      'items': [
        for (final i in items)
          {'productId': i[0], 'name': i[1], 'size': i[2], 'quantity': i[3], 'unitPrice': (i[4] as int) / 100},
      ],
      'summary': {
        'subtotal': (o['subtotal'] as int) / 100,
        'deliveryFeeOriginal': (o['fee_original'] as int) / 100,
        'deliveryFee': (o['fee'] as int) / 100,
        'discount': (o['discount'] as int) / 100,
        'discountLabel': o['discount_label'],
        'total': (o['total'] as int) / 100,
      },
      'createdAt': utc(o['created_at'] as DateTime),
      'estimatedMinutes': o['estimated_minutes'],
      'courier': o['courier_name'] == null ? null : {'name': o['courier_name'], 'phone': o['courier_phone']},
    };
  }

  static TypedValue<Object> _numeric(int cents) =>
      TypedValue(Type.numeric, '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}');

  /// Corpo normalizado (chaves em ordem) para comparar repetições com a mesma chave.
  static String canonicalJson(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((k) => k.toString()).toList()..sort();
      return '{${keys.map((k) => '${jsonEncode(k)}:${canonicalJson(value[k])}').join(',')}}';
    }
    if (value is List) return '[${value.map(canonicalJson).join(',')}]';
    return jsonEncode(value);
  }
}

typedef QueryFn = Future<Result> Function(String sql, [Map<String, Object?> params]);

class _CreateOutcome {
  _CreateOutcome._({this.orderId, this.replayed = false, this.reusedKey = false, this.error});
  factory _CreateOutcome.created(String id) => _CreateOutcome._(orderId: id);
  factory _CreateOutcome.replay(String id) => _CreateOutcome._(orderId: id, replayed: true);
  factory _CreateOutcome.reused() => _CreateOutcome._(reusedKey: true);
  factory _CreateOutcome.failed(Response error) => _CreateOutcome._(error: error);

  final String? orderId;
  final bool replayed;
  final bool reusedKey;
  final Response? error;
}
