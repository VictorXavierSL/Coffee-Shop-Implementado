import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../catalog/review_routes.dart';
import '../fiscal/invoice_service.dart';
import '../cart/cart_service.dart';
import '../coupons/coupon_service.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../map/map_service.dart';
import '../payments/payment_gateway.dart';
import '../payments/payment_scenario.dart';
import '../notifications/notification_service.dart';
import '../payments/pix_service.dart';
import '../validation/validator.dart';
import 'delivery_routes.dart';
import 'order_status.dart';
import 'pricing.dart';

/// `POST /orders/quote`, `POST /orders`, `GET /orders/{id}` e o avanço de demonstração.
class OrderRoutes {
  OrderRoutes(this.ctx);
  final AppContext ctx;

  static const refundedReason = 'Não foi possível concluir o pedido. O valor foi estornado.';
  static const timeoutReason = 'O banco não respondeu a tempo. O valor foi estornado.';

  Future<Response> quote(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final invalid = _checkBody(body, order: false);
    if (invalid != null) return invalid;
    final priced = await _price(ctx.db.query, body, userId: request.userId);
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
    // 1.3.0 (007 R8): sem items o pedido é o carrinho; com items, o corpo obsoleto da 1.2.0.
    return body.containsKey('items') ? _createLegacy(request, key, body) : _createFromCart(request, key, body);
  }

  // ---------------------------------------------------------- 1.3.0: carrinho

  /// Checkout em 3 passos (007 research R2): transação curta cria o pedido `awaiting_payment` e a
  /// tentativa `pending`; o banco é chamado **fora** da transação; outra transação curta aplica.
  Future<Response> _createFromCart(Request request, String key, Map<String, dynamic> body) async {
    final problems = [...Validator.orderBody(body, order: true), ...Validator.orderPayment(body)];
    if (problems.isNotEmpty) return validationError(problems);
    final payment = body['paymentMethod'] as String;
    if (!Validator.paymentMethods.contains(payment)) {
      return apiError(422, 'invalid_payment_method', 'Forma de pagamento inválida. Use Pix, crédito ou débito.');
    }
    final isCard = payment != 'pix';
    if (!isCard && body['card'] != null) return validationError([Validator.field('card', 'not_allowed')]);
    final delivery = body['deliveryType'] == 'deliver';
    final address = body['address'] as Map?;

    final userId = request.userId;
    final requestHash = sha256.convert(utf8.encode(canonicalJson(body))).toString();
    final now = ctx.now().toUtc();

    final outcome = await ctx.db.transaction<_CreateOutcome>((tx) async {
      Future<Result> q(String sql, [Map<String, Object?> p = const {}]) => tx.execute(Sql.named(sql), parameters: p);

      final previous = await _previousKey(q, userId, key, requestHash, now);
      if (previous != null) return previous;

      await CartService.lock(tx, userId, now);
      // 023 (R6): o que ficou indisponível sai antes do preço; o total esperado acusa a mudança.
      await CartService.refresh(q, userId);
      // 015 (regra 9): com um Pix valendo, o carrinho está no meio de um pagamento.
      final pending = await PixService.pendingPayment(q, userId, now);
      if (pending != null) {
        return _CreateOutcome.failed(apiError(409, 'pending_payment',
            'Você tem um Pix aguardando pagamento. Pague ou desista dele antes de outro pedido.',
            details: {'orderId': pending['orderId']}));
      }
      final lines = await CartService.rows(q, userId);
      if (lines.isEmpty) return _CreateOutcome.failed(apiError(400, 'empty_cart', 'Adicione ao menos um item.'));
      if (delivery && address == null) {
        return _CreateOutcome.failed(apiError(422, 'address_required', 'Informe o endereço de entrega.'));
      }
      ({String brand, String last4})? card;
      if (isCard) {
        final cardBody = body['card'] as Map?;
        if (cardBody == null) {
          return _CreateOutcome.failed(
              apiError(422, 'card_required', 'Escolha um cartão e informe o código de segurança.'));
        }
        final r = await q('SELECT brand, last4 FROM saved_cards WHERE id = @id AND user_id = @user',
            {'id': cardBody['savedCardId'], 'user': userId});
        if (r.isEmpty) return _CreateOutcome.failed(apiError(404, 'card_not_found', 'Cartão não encontrado.'));
        card = (brand: r.first[0] as String, last4: r.first[1] as String);
      }
      for (final l in lines) {
        if (!l.isAvailable) {
          return _CreateOutcome.failed(apiError(422, 'product_unavailable', '${l.name} está indisponível no momento.'));
        }
      }
      final base = await CartService.summaryOf(q, lines, delivery: delivery, userId: userId);
      // 022-A (R6): o cupom é revalidado na transação; se saiu, o total mudou.
      final coupon = await CouponService.revalidate(q, userId, [for (final l in lines) l.priced], base, now);
      if (coupon.notice != null) {
        final cart = await CartService.cartJson(q, userId,
            deliveryType: body['deliveryType'] as String, notices: [coupon.notice!], now: now);
        return _CreateOutcome.failed(apiError(
            409, 'total_changed', 'Os valores mudaram. Confira o total antes de pagar.',
            details: {'cart': cart}));
      }
      // R7: o mesmo cupom num pedido ainda esperando pagamento.
      if (coupon.coupon != null && await CouponService.reservedElsewhere(q, userId, coupon.coupon!)) {
        return _CreateOutcome.failed(CouponService.rejection('coupon_already_used', coupon.coupon));
      }
      final summary = coupon.summary;
      final expected = body['expectedTotal'] as num?;
      if (expected != null && (expected * 100).round() != summary.totalCents) {
        final cart = await CartService.cartJson(q, userId, deliveryType: body['deliveryType'] as String, now: now);
        return _CreateOutcome.failed(apiError(
            409, 'total_changed', 'Os valores mudaram. Confira o total antes de pagar.',
            details: {'cart': cart}));
      }

      final orderId = await _insertOrder(q,
          userId: userId,
          body: body,
          status: 'awaiting_payment',
          summary: summary,
          lines: [for (final l in lines) l.priced],
          now: now);
      if (coupon.coupon != null) await CouponService.reserve(q, userId, coupon.coupon!, orderId);
      final attemptId = await insertAttempt(q,
          orderId: orderId, method: payment, amountCents: summary.totalCents, status: 'pending', card: card, now: now);
      await _saveKey(q, userId, key, requestHash, orderId, now);
      if (!isCard) {
        // 015: o Pix não espera o banco; a cobrança sai na resposta e o PixSettler decide depois.
        await PixService.create(q,
            gateway: ctx.pixGateway,
            orderId: orderId,
            attemptId: attemptId,
            amountCents: summary.totalCents,
            scenarios: [for (final l in lines) l.scenario],
            cartLineIds: [for (final l in lines) l.lineId],
            expiry: ctx.config.pixExpiry,
            now: now);
        return _CreateOutcome.created(orderId);
      }
      return _CreateOutcome.created(orderId,
          charge: ChargeRequest(
            attemptId: attemptId,
            amountCents: summary.totalCents,
            method: payment,
            scenarios: [for (final l in lines) l.scenario],
            cardBrand: card?.brand,
            cardLast4: card?.last4,
          ),
          lineIds: [for (final l in lines) l.lineId]);
    });

    final early = outcome.response;
    if (early != null) return early;
    final charge = outcome.charge;
    if (charge != null) await _settle(outcome.orderId!, charge, userId, outcome.lineIds);
    await InvoiceService.ensure(ctx, outcome.orderId!); // 018: nota fora da transação do pagamento
    final order = await orderJson(ctx.db.query, outcome.orderId!, now: ctx.now().toUtc());
    return jsonCreated(order!, headers: outcome.replayed ? const {'idempotent-replayed': 'true'} : const {});
  }

  /// Passos 2 e 3: chama o banco (fora da transação, com tempo limite) e aplica o resultado.
  Future<void> _settle(String orderId, ChargeRequest charge, String userId, List<String> lineIds) async {
    GatewayResult result;
    var timedOut = false;
    try {
      result = await ctx.paymentGateway.charge(charge).timeout(ctx.config.paymentTimeout);
    } on TimeoutException {
      // Sem resposta a tempo: pede o estorno do que tiver sido aprovado (research R5).
      timedOut = true;
      result = const GatewayResult(GatewayStatus.approved);
      await ctx.paymentGateway.refund(charge.attemptId, 'timeout');
    }
    final approved = result.status == GatewayStatus.approved;
    final refund = timedOut ||
        (approved && PaymentScenario.confirmationFails(charge.scenarios, mode: ctx.config.paymentSimulation));
    if (refund && !timedOut) await ctx.paymentGateway.refund(charge.attemptId, 'confirmation_failed');
    final now = ctx.now().toUtc();

    await ctx.db.transaction((tx) async {
      Future<Result> q(String sql, [Map<String, Object?> p = const {}]) => tx.execute(Sql.named(sql), parameters: p);
      final String status;
      final String? reason;
      if (refund) {
        status = 'refunded';
        reason = timedOut ? timeoutReason : refundedReason;
        await q('''
          INSERT INTO refunds (attempt_id, amount, reason, created_at) VALUES (@id, @amount, @why, @now)
          ON CONFLICT (attempt_id) DO NOTHING''', {
          'id': charge.attemptId,
          'amount': numeric(charge.amountCents),
          'why': timedOut ? 'timeout' : 'confirmation_failed',
          'now': now
        });
      } else if (approved) {
        status = 'approved';
        reason = null;
      } else {
        status = 'declined';
        reason = result.reason ?? SimulatedPaymentGateway.declinedReason;
      }
      await q('''
        UPDATE payment_attempts SET status = @status, reason = @reason, decided_at = @now
         WHERE id = @id AND status = 'pending' ''',
          {'status': status, 'reason': reason, 'now': now, 'id': charge.attemptId});
      await q("UPDATE orders SET status = @status WHERE id = @id AND status = 'awaiting_payment'",
          {'status': status == 'approved' ? 'placed' : 'not_paid', 'id': orderId});
      // 022-A (R6): o cupom só vira usado na aprovação; senão volta a ficar disponível.
      status == 'approved' ? await CouponService.consume(q, orderId, now) : await CouponService.release(q, orderId);
      // 020: "Pedido confirmado" ou "O valor de R$ X foi estornado".
      if (status == 'approved') await NotificationService.emit(q, orderId, 'order_confirmed', now);
      if (status == 'refunded') await NotificationService.emitForAttempt(q, charge.attemptId, 'payment_refunded', now);
      if (status == 'approved') {
        // Aprovado: o carrinho sai na mesma transação (só as linhas que viraram o pedido).
        await q('DELETE FROM cart_lines WHERE user_id = @user AND id = ANY(@ids)',
            {'user': userId, 'ids': TypedValue(Type.textArray, lineIds)});
      }
    });
    ctx.log('${utc(now)} pagamento $orderId: ${refund ? 'estornado' : approved ? 'aprovado' : 'recusado'}');
  }

  // ------------------------------------------------------- 1.2.0: corpo obsoleto

  /// Corpo com `items` (1.2.0, obsoleto; some na 2.0.0): pago na hora, sem banco nem cartão.
  Future<Response> _createLegacy(Request request, String key, Map<String, dynamic> body) async {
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

    // Tudo numa transação: a trava da chave faz a 2ª requisição simultânea esperar.
    final outcome = await ctx.db.transaction<_CreateOutcome>((tx) async {
      Future<Result> q(String sql, [Map<String, Object?> p = const {}]) => tx.execute(Sql.named(sql), parameters: p);

      final previous = await _previousKey(q, userId, key, requestHash, now);
      if (previous != null) return previous;

      final priced = await _price(q, body, userId: userId);
      if (priced.error != null) return _CreateOutcome.failed(priced.error!);
      final id = await _insertOrder(q,
          userId: userId, body: body, status: 'placed', summary: priced.summary!, lines: priced.lines, now: now);
      await insertAttempt(q,
          orderId: id, method: payment, amountCents: priced.summary!.totalCents, status: 'approved', now: now);
      await NotificationService.emit(q, id, 'order_confirmed', now); // 020
      await _saveKey(q, userId, key, requestHash, id, now);
      return _CreateOutcome.created(id);
    });

    final early = outcome.response;
    if (early != null) return early;
    await InvoiceService.ensure(ctx, outcome.orderId!); // 018: nota fora da transação do pagamento
    final order = await orderJson(ctx.db.query, outcome.orderId!, now: ctx.now().toUtc());
    return jsonCreated(order!, headers: outcome.replayed ? const {'idempotent-replayed': 'true'} : const {});
  }

  // ---------------------------------------------------------------- consultas

  /// Consulta sem efeito colateral: só do dono, nunca muda o pedido.
  Future<Response> get(Request request, String id) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    // 016 R3: os prazos da entrega também valem na leitura.
    await DeliveryRoutes.tick(ctx, id, ctx.now().toUtc());
    final order = await orderJson(ctx.db.query, id, ownerId: request.userId, now: ctx.now().toUtc());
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
          Sql.named('UPDATE orders SET status = @next, estimated_minutes = @minutes, '
              "out_for_delivery_at = CASE WHEN @next = 'on_the_way' THEN @now ELSE out_for_delivery_at END, "
              "at_door_at = CASE WHEN @next = 'at_door' THEN @now ELSE at_door_at END "
              'WHERE id = @id'),
          parameters: {
            'now': ctx.now().toUtc(),
            'id': id,
            'next': next,
            'minutes': OrderStatusMachine.nextMinutes(r.first[2] as int, next),
          },
        );
        await NotificationService.onStatus(
            (sql, [params = const {}]) => tx.execute(Sql.named(sql), parameters: params), id, status, next, ctx.now().toUtc());
      }
      return orderJson((sql, [params = const {}]) => tx.execute(Sql.named(sql), parameters: params), id,
          now: ctx.now().toUtc());
    });
    if (order == null) return apiError(404, 'order_not_found', 'Pedido não encontrado.');
    return jsonOk(order);
  }

  // ------------------------------------------------------------------ apoio

  /// Repetição da chave (24 h): mesmo corpo → o pedido já criado; outro corpo → `422`. Trava a
  /// chave antes de olhar, para requisições simultâneas com a mesma chave ficarem em fila.
  Future<_CreateOutcome?> _previousKey(QueryFn q, String userId, String key, String hash, DateTime now) async {
    await q('SELECT pg_advisory_xact_lock(hashtext(@lock))', {'lock': '$userId|$key'});
    final previous = await q('''
      SELECT request_hash, order_id FROM idempotency_keys
       WHERE user_id = @user AND key = @key AND created_at > @since''',
        {'user': userId, 'key': key, 'since': now.subtract(const Duration(hours: 24))});
    if (previous.isNotEmpty) {
      if (previous.first[0] != hash) return _CreateOutcome.reused();
      return _CreateOutcome.replay(previous.first[1] as String);
    }
    // Chave vencida (mais de 24 h): sai para ser gravada de novo.
    await q('DELETE FROM idempotency_keys WHERE user_id = @user AND key = @key', {'user': userId, 'key': key});
    return null;
  }

  Future<void> _saveKey(QueryFn q, String userId, String key, String hash, String orderId, DateTime now) => q('''
        INSERT INTO idempotency_keys (user_id, key, request_hash, order_id, created_at)
        VALUES (@user, @key, @hash, @order, @now)''',
      {'user': userId, 'key': key, 'hash': hash, 'order': orderId, 'now': now});

  Future<String> _insertOrder(
    QueryFn q, {
    required String userId,
    required Map<String, dynamic> body,
    required String status,
    required PriceSummary summary,
    required List<PricedLine> lines,
    required DateTime now,
  }) async {
    final delivery = body['deliveryType'] == 'deliver';
    final address = body['address'] as Map?;
    final settings = await _settings(q);
    // 008: destino e distância gravados no pedido (posição do entregador e taxa, research R5).
    final point = delivery ? await MapService.addressPoint(q, userId) : null;
    final distance = point == null ? null : await MapService.distanceTo(q, point.point);
    final seq = await q("SELECT nextval('order_seq')");
    final id = 'ord_${seq.first[0]}';
    await q('''
      INSERT INTO orders (id, user_id, status, delivery_type, address_title, address_line, payment_method,
                          subtotal, delivery_fee_original, delivery_fee, discount, discount_label, total,
                          estimated_minutes, courier_name, courier_phone, created_at, coupon_code, coupon_discount,
                          dest_lat, dest_lng, distance_m, cancellation_fee_percent, address_district)
      VALUES (@id, @user, @status, @type, @atitle, @aline, @payment,
              @subtotal, @feeOriginal, @fee, @discount, @label, @total,
              @minutes, @courierName, @courierPhone, @now, @couponCode, @couponDiscount,
              @destLat, @destLng, @distance, @cancelPercent,
              CASE WHEN @type = 'deliver' THEN (SELECT district FROM addresses WHERE user_id = @user) END)''', {
      'destLat': point?.point.lat,
      'destLng': point?.point.lng,
      'distance': distance,
      // 016 R6: taxa de cancelamento do momento da compra.
      'cancelPercent': TypedValue(Type.numeric, double.tryParse(settings['cancellation_fee_percent'] ?? '')?.toString() ?? '10'),
      'couponCode': summary.couponCode,
      'couponDiscount': numeric(summary.couponCents),
      'id': id,
      'user': userId,
      'status': status,
      'type': body['deliveryType'],
      'atitle': delivery ? (address!['title'] as String).trim() : null,
      'aline': delivery ? (address!['line'] as String).trim() : null,
      'payment': body['paymentMethod'],
      'subtotal': numeric(summary.subtotalCents),
      'feeOriginal': numeric(summary.feeOriginalCents),
      'fee': numeric(summary.feeCents),
      'discount': numeric(summary.discountCents),
      'label': summary.discountLabel,
      'total': numeric(summary.totalCents),
      'minutes': OrderStatusMachine.initialMinutes(delivery: delivery),
      'courierName': delivery ? settings['courier_name'] : null,
      'courierPhone': delivery ? settings['courier_phone'] : null,
      'now': now,
    });
    for (var i = 0; i < lines.length; i++) {
      final l = lines[i];
      await q('''
        INSERT INTO order_items (order_id, line, product_id, name, size, quantity, unit_price,
                                 customization, customization_summary, extras_total, size_ml, image_url,
                                 unit_cost, extras_cost)
        VALUES (@id, @line, @product, @name, @size, @qty, @price, @custom, @customSummary, @extras,
                (SELECT ml FROM product_sizes WHERE product_id = @product AND code = @size),
                (SELECT image_url FROM products WHERE id = @product),
                COALESCE((SELECT cost FROM product_sizes WHERE product_id = @product AND code = @size), 0),
                COALESCE((SELECT sum(e.cost * (x ->> 'quantity')::int)
                            FROM jsonb_array_elements(COALESCE(@custom -> 'extras', '[]'::jsonb)) x
                            JOIN extras e ON e.id = x ->> 'id'), 0) * CAST(@qty AS INTEGER))''', {
        'id': id,
        'line': i + 1,
        'product': l.productId,
        'name': l.name,
        'size': l.size,
        'qty': l.quantity,
        'price': numeric(l.unitCents),
        'custom': TypedValue(Type.jsonb, l.customization),
        'customSummary': l.customizationSummary,
        'extras': numeric(l.extraCents * l.quantity),
      });
    }
    return id;
  }

  /// Tentativa de pagamento ligada ao pedido (`orders.payment_attempt_id`).
  static Future<String> insertAttempt(
    QueryFn q, {
    required String orderId,
    required String method,
    required int amountCents,
    required String status,
    ({String brand, String last4})? card,
    required DateTime now,
  }) async {
    final seq = await q("SELECT nextval('payment_attempt_seq')");
    final id = 'pay_${seq.first[0]}';
    await q('''
      INSERT INTO payment_attempts (id, order_id, method, amount, status, reason, card_brand, card_last4,
                                    created_at, decided_at)
      VALUES (@id, @order, @method, @amount, @status, NULL, @brand, @last4, @now, @decided)''', {
      'id': id,
      'order': orderId,
      'method': method,
      'amount': numeric(amountCents),
      'status': status,
      'brand': card?.brand,
      'last4': card?.last4,
      'now': now,
      'decided': status == 'pending' ? null : now,
    });
    await q('UPDATE orders SET payment_attempt_id = @attempt WHERE id = @order', {'attempt': id, 'order': orderId});
    return id;
  }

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

  /// Calcula os valores em centavos com os preços do banco (corpo com `items`).
  Future<({Response? error, PriceSummary? summary, List<PricedLine> lines})> _price(
      QueryFn q, Map<String, dynamic> body, {String? userId}) async {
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
    final fees = await CartService.fees(q, userId: userId);
    final summary = PriceSummary.of(
      lines,
      delivery: body['deliveryType'] == 'deliver',
      feeOriginalCents: fees.original,
      feeCents: fees.charged,
    );
    return (error: null, summary: summary, lines: lines);
  }

  static ({Response? error, PriceSummary? summary, List<PricedLine> lines}) _fail(Response r) =>
      (error: r, summary: null, lines: const <PricedLine>[]);

  /// Pedido no formato do contrato. Com [ownerId], só se for desse cliente.
  static Future<Map<String, Object?>?> orderJson(QueryFn q, String id, {String? ownerId, DateTime? now}) async {
    final r = await q('''
      SELECT o.id, o.user_id, o.status, o.delivery_type, o.address_title, o.address_line, o.payment_method,
             (o.subtotal * 100)::int AS subtotal, (o.delivery_fee_original * 100)::int AS fee_original,
             (o.delivery_fee * 100)::int AS fee, (o.discount * 100)::int AS discount, o.discount_label,
             (o.total * 100)::int AS total, o.estimated_minutes, o.courier_name, o.courier_phone, o.created_at,
             o.coupon_code, (o.coupon_discount * 100)::int AS coupon_discount,
             pa.id AS attempt_id, pa.method AS attempt_method, pa.status AS attempt_status, pa.reason AS attempt_reason,
             pa.card_brand, pa.card_last4,
             o.at_door_at, o.door_seen_at, o.customer_confirmed_at, o.courier_mark, o.cancel_reason, o.cancelled_at,
             rf.status AS refund_status, (rf.amount * 100)::int AS refund_amount,
             (rf.retained_delivery_fee * 100)::int AS refund_delivery, (rf.retained_cancellation_fee * 100)::int AS refund_cancel,
             nf.status AS nf_status, nf.number AS nf_number, nf.series AS nf_series, nf.access_key AS nf_key,
             nf.issued_at AS nf_issued, nf.cancelled_at AS nf_cancelled
        FROM orders o LEFT JOIN payment_attempts pa ON pa.id = o.payment_attempt_id
        LEFT JOIN refunds rf ON rf.attempt_id = o.payment_attempt_id AND rf.kind = 'cancellation'
        LEFT JOIN invoices nf ON nf.order_id = o.id
       WHERE o.id = @id''', {'id': id});
    if (r.isEmpty) return null;
    final o = r.first.toColumnMap();
    if (ownerId != null && o['user_id'] != ownerId) return null;
    final items = await q('''
      SELECT product_id, name, size, quantity, (unit_price * 100)::int, size_ml, image_url, customization_summary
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
          {
            'productId': i[0],
            'name': i[1],
            'size': i[2],
            'quantity': i[3],
            'unitPrice': (i[4] as int) / 100,
            // 1.4.0 (016 R8): do momento da compra; antigos pelo tamanho.
            'sizeMl': i[5] ?? const {'S': 150, 'M': 250, 'L': 350}[i[2]],
            'imageUrl': i[6],
            'customizationSummary': i[7],
          },
      ],
      'summary': {
        'subtotal': (o['subtotal'] as int) / 100,
        'deliveryFeeOriginal': (o['fee_original'] as int) / 100,
        'deliveryFee': (o['fee'] as int) / 100,
        'discount': (o['discount'] as int) / 100,
        'discountLabel': o['discount_label'],
        'total': (o['total'] as int) / 100,
        if (o['coupon_code'] != null)
          'coupon': {
            'code': o['coupon_code'],
            'amount': (o['coupon_discount'] as int) / 100,
            'label': 'Desconto (${o['coupon_code']})',
          },
      },
      'createdAt': utc(o['created_at'] as DateTime),
      'estimatedMinutes': o['estimated_minutes'],
      'courier': o['courier_name'] == null ? null : {'name': o['courier_name'], 'phone': o['courier_phone']},
      'payment': {
        'attemptId': o['attempt_id'] ?? 'pay_${o['id']}',
        'method': o['attempt_method'] ?? o['payment_method'],
        'status': o['attempt_status'] ?? 'approved',
        'reason': o['attempt_reason'],
        'cardBrand': o['card_brand'],
        'cardLast4': o['card_last4'],
      },
      // 1.4.0 (016): progresso da entrega (a marcação escondida do entregador nunca sai, FR-025).
      'delivery': {
        'atDoorAt': o['at_door_at'] == null ? null : utc(o['at_door_at'] as DateTime),
        'doorSeen': o['door_seen_at'] != null,
        'customerConfirmed': o['customer_confirmed_at'] != null,
        'courierDelivered': o['courier_mark'] == 'delivered',
        'notice': o['status'] == 'at_door' && o['courier_mark'] == 'absent' ? 'absent_retry' : null,
      },
      'cancellation': o['cancel_reason'] == null
          ? null
          : {
              'reason': o['cancel_reason'],
              'cancelledAt': utc(o['cancelled_at'] as DateTime),
              'refund': o['refund_status'] == null
                  ? null
                  : {
                      'status': o['refund_status'],
                      'amount': (o['refund_amount'] as int) / 100,
                      'retainedDeliveryFee': (o['refund_delivery'] as int) / 100,
                      'retainedCancellationFee': (o['refund_cancel'] as int) / 100,
                      'method': o['attempt_method'] ?? o['payment_method'],
                      'cardLast4': o['card_last4'],
                    },
            },
      // 018: resumo da nota (null sem pagamento aprovado).
      'invoice': o['nf_status'] == null
          ? null
          : {
              'status': o['nf_status'],
              'number': o['nf_number'],
              'series': o['nf_series'],
              'accessKey': o['nf_key'],
              'issuedAt': o['nf_issued'] == null ? null : utc(o['nf_issued'] as DateTime),
              'cancelledAt': o['nf_cancelled'] == null ? null : utc(o['nf_cancelled'] as DateTime),
            },
      // 1.4.0 (019): avaliação do pedido e cafés ainda sem avaliação (null se não foi recebido).
      'rating': await ReviewRoutes.orderState(q, id, o['user_id'] as String, o['status'] as String),
      // 015: a cobrança Pix mais recente (null fora do Pix e no corpo antigo).
      'pix': o['payment_method'] == 'pix' ? await PixService.latestJson(q, id, now ?? DateTime.now().toUtc()) : null,
    };
  }

  static TypedValue<Object> numeric(int cents) =>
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
  _CreateOutcome._(
      {this.orderId, this.replayed = false, this.reusedKey = false, this.error, this.charge, this.lineIds = const []});
  factory _CreateOutcome.created(String id, {ChargeRequest? charge, List<String> lineIds = const []}) =>
      _CreateOutcome._(orderId: id, charge: charge, lineIds: lineIds);
  factory _CreateOutcome.replay(String id) => _CreateOutcome._(orderId: id, replayed: true);
  factory _CreateOutcome.reused() => _CreateOutcome._(reusedKey: true);
  factory _CreateOutcome.failed(Response error) => _CreateOutcome._(error: error);

  final String? orderId;
  final bool replayed;
  final bool reusedKey;
  final Response? error;

  /// Cobrança a fazer fora da transação (só no pedido novo do carrinho).
  final ChargeRequest? charge;
  final List<String> lineIds;

  /// Resposta antecipada: erro ou chave reutilizada com outro corpo.
  Response? get response {
    if (error != null) return error;
    if (reusedKey) {
      return apiError(422, 'idempotency_key_reused',
          'Esta tentativa de compra já foi usada com outro pedido. Revise o carrinho e tente de novo.');
    }
    return null;
  }
}
