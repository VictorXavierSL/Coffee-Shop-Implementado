import 'dart:convert';
import 'dart:math';

import '../models/models.dart';
import '../utils/card_format.dart';
import 'api_client.dart';
import 'mock_customization.dart';
import 'mock_database.dart';
import 'mock_validation.dart';

/// Carrinho, cartões salvos e checkout da onda 4 no simulador (007, contrato 1.3.0), **só para
/// testes**. Mesmas regras do servidor (`server/lib/src/cart/` e `orders/order_routes.dart`).
///
/// Diferenças do servidor: o banco responde na hora (sem espera nem tempo limite) e os cafés
/// comuns aprovam conforme [approvalRate] (padrão 1.0, para os testes não variarem).
class MockCart {
  MockCart(this._db);

  final MockDatabase _db;

  /// Opções de personalização (023).
  final customization = MockCustomization();

  static const maxLines = 30;
  static const maxQuantity = 20;
  static const cardLimit = 5;
  static const declinedReason = 'Pagamento recusado pelo banco. Tente outra forma de pagamento.';
  static const refundedReason = 'Não foi possível concluir o pedido. O valor foi estornado.';

  /// Cenários do pagamento simulado (os mesmos do seed do servidor; docs/SIMULACOES.md).
  static const scenarios = {
    'p_caffe_mocha': 'always_approve',
    'p_americano': 'always_approve',
    'p_mocha_fusi': 'always_decline',
    'p_caffe_panna': 'refund_after_approval',
  };

  /// Chance de aprovar um café comum (`PAYMENT_APPROVAL_RATE` do servidor).
  double approvalRate = 1.0;
  Random random = Random();

  /// conta → linhas na ordem em que entraram.
  late Map<String, List<Json>> _lines;
  late Map<String, List<Json>> _cards;

  /// 021-B.
  List<Json> cardsOf(String userId) => [...?_cards[userId]];
  void forgetUser(String userId) {
    _cards.remove(userId);
    _lines.remove(userId);
  }
  var _lineSeq = 0;
  var _attemptSeq = 0;

  void reset() {
    _lines = {};
    _cards = {
      'u_1': [
        {
          'id': 'card_ana',
          'brand': 'visa',
          'last4': '4242',
          'holderName': 'ANA SOUZA',
          'expiryMonth': 12,
          'expiryYear': 2030,
        },
      ],
    };
    _lineSeq = 0;
    _attemptSeq = 0;
    _pix = [];
    _pixSeq = 0;
    customization.reset();
  }

  // ------------------------------------------------------------------ carrinho

  ApiResponse get(String userId, Map<String, String> query) {
    final delivery = query['deliveryType'];
    if (delivery != null && !MockValidation.deliveryTypes.contains(delivery)) {
      return _validation([MockValidation.field('deliveryType', 'enum')]);
    }
    return ApiResponse(200, cartJson(userId, deliveryType: delivery ?? 'deliver'));
  }

  ApiResponse add(String userId, Json body) {
    final problems = [...MockValidation.cartItem(body), ...MockCustomization.shape(body['customization'])];
    if (problems.isNotEmpty) return _validation(problems);
    final productId = body['productId'] as String;
    final size = body['size'] as String;
    final quantity = body['quantity'] as int;
    final product = _db.findProduct(productId);
    if (product == null) return _error(404, 'product_not_found', 'Produto não encontrado.');
    if (!(product['sizes'] as List).cast<Json>().any((s) => s['code'] == size)) {
      return _error(422, 'invalid_size', 'Tamanho indisponível.');
    }
    if (product['isAvailable'] != true) {
      return _error(422, 'product_unavailable', '${product['name']} está indisponível no momento.');
    }
    final custom = customization.validate(body['customization'] as Map?, productId);
    if (custom.value == null) return _invalidCustomization(custom.problems);
    final key = MockCustomization.mergeKey(productId, size, custom.value!);
    final lines = _lines.putIfAbsent(userId, () => []);
    final same = lines.where((l) => _keyOf(l) == key).firstOrNull;
    if (same != null) {
      final total = (same['quantity'] as int) + quantity;
      if (total > maxQuantity) return _quantityLimit();
      same['quantity'] = total;
    } else {
      if (lines.length >= maxLines) {
        return _error(422, 'cart_full', 'Seu carrinho já tem $maxLines itens diferentes.');
      }
      lines.add({
        'lineId': 'cl_${++_lineSeq}',
        'productId': productId,
        'size': size,
        'quantity': quantity,
        'customization': custom.value,
      });
    }
    return ApiResponse(200, cartJson(userId));
  }

  ApiResponse update(String userId, String lineId, Json body) {
    final idProblems = MockValidation.pathId(lineId);
    if (idProblems.isNotEmpty) return _validation(idProblems);
    final problems = MockValidation.quantity(body['quantity']);
    if (problems.isNotEmpty) return _validation(problems);
    final line = (_lines[userId] ?? const []).where((l) => l['lineId'] == lineId).firstOrNull;
    if (line == null) return _error(404, 'cart_line_not_found', 'Este item não está mais no carrinho.');
    line['quantity'] = body['quantity'];
    return ApiResponse(200, cartJson(userId));
  }

  /// `PUT /me/cart/items/{lineId}` (023): tamanho, quantidade e personalização; igual a outra
  /// linha → as duas viram uma só (até 20).
  ApiResponse edit(String userId, String lineId, Json body) {
    final idProblems = MockValidation.pathId(lineId);
    if (idProblems.isNotEmpty) return _validation(idProblems);
    final size = body['size'];
    final problems = [
      if (size is! String || !const {'S', 'M', 'L'}.contains(size))
        MockValidation.field('size', size == null ? 'required' : 'enum'),
      ...MockValidation.quantity(body['quantity']),
      if (body['customization'] == null) MockValidation.field('customization', 'required'),
      ...MockCustomization.shape(body['customization']),
    ];
    if (problems.isNotEmpty) return _validation(problems);
    final lines = _lines[userId] ?? <Json>[];
    final line = lines.where((l) => l['lineId'] == lineId).firstOrNull;
    if (line == null) return _error(404, 'cart_line_not_found', 'Este item não está mais no carrinho.');
    final productId = line['productId'] as String;
    final product = _db.findProduct(productId)!;
    if (!(product['sizes'] as List).cast<Json>().any((s) => s['code'] == size)) {
      return _error(422, 'invalid_size', 'Tamanho indisponível.');
    }
    if (product['isAvailable'] != true) {
      return _error(422, 'product_unavailable', '${product['name']} está indisponível no momento.');
    }
    final custom = customization.validate(body['customization'] as Map, productId);
    if (custom.value == null) return _invalidCustomization(custom.problems);
    final quantity = body['quantity'] as int;
    final key = MockCustomization.mergeKey(productId, size as String, custom.value!);
    final same = lines.where((l) => l['lineId'] != lineId && _keyOf(l) == key).firstOrNull;
    if (same != null) {
      final total = (same['quantity'] as int) + quantity;
      if (total > maxQuantity) return _quantityLimit();
      same['quantity'] = total;
      lines.remove(line);
    } else {
      line
        ..['size'] = size
        ..['quantity'] = quantity
        ..['customization'] = custom.value;
    }
    return ApiResponse(200, cartJson(userId));
  }

  String _keyOf(Json line) => MockCustomization.mergeKey(
      line['productId'] as String, line['size'] as String, _canonical(line));

  Json _canonical(Json line) =>
      (line['customization'] as Json?) ?? customization.validate(null, line['productId'] as String).value!;

  /// Tira das linhas o que ficou indisponível, junta as que ficaram iguais e devolve os avisos (R6).
  List<Json> _refresh(String userId) {
    final lines = _lines[userId];
    if (lines == null) return const [];
    final notices = <Json>[];
    for (final line in [...lines]) {
      final product = _db.findProduct(line['productId'] as String);
      if (product == null) continue;
      final clean = customization.dropUnavailable(_canonical(line), product['id'] as String, product['name'] as String);
      if (clean.removed.isEmpty) continue;
      for (final m in clean.removed) {
        notices.add({'code': 'customization_removed', 'message': m});
      }
      line['customization'] = clean.value;
      final same = lines.where((l) => !identical(l, line) && _keyOf(l) == _keyOf(line)).firstOrNull;
      if (same != null) {
        final total = (same['quantity'] as int) + (line['quantity'] as int);
        same['quantity'] = total > maxQuantity ? maxQuantity : total;
        lines.remove(line);
      }
    }
    return notices;
  }

  static ApiResponse _invalidCustomization(List<Json> fields) => ApiResponse(422, {
        'error': {
          'code': 'invalid_customization',
          'message': 'Essa personalização não está disponível para este café.',
          'details': {'fields': fields},
        },
      });

  /// Idempotente: linha ausente também devolve `200` com o carrinho.
  ApiResponse remove(String userId, String lineId) {
    final idProblems = MockValidation.pathId(lineId);
    if (idProblems.isNotEmpty) return _validation(idProblems);
    _lines[userId]?.removeWhere((l) => l['lineId'] == lineId);
    return ApiResponse(200, cartJson(userId));
  }

  /// Linhas com o preço de agora (sempre recalculado do catálogo).
  List<Json> rows(String userId) => [
        for (final l in _lines[userId] ?? const <Json>[])
          if (_db.findProduct(l['productId'] as String) case final p?) _row(l, p),
      ];

  Json _row(Json line, Json product) {
    final size = (product['sizes'] as List).cast<Json>().firstWhere((s) => s['code'] == line['size']);
    final custom = _canonical(line);
    final productId = product['id'] as String;
    final unitCents = ((size['price'] as num) * 100).round() + customization.extraCents(productId, custom);
    final quantity = line['quantity'] as int;
    return {
      'lineId': line['lineId'],
      'productId': product['id'],
      'name': product['name'],
      'imageUrl': product['imageUrl'],
      'size': line['size'],
      'quantity': quantity,
      'unitPrice': unitCents / 100,
      'lineTotal': unitCents * quantity / 100,
      'isAvailable': product['isAvailable'] == true,
      'customization': custom,
      'customizationSummary': customization.summary(productId, custom),
    };
  }

  /// Taxa pela distância até o endereço da conta (008 FR-010), igual à do servidor.
  Json summaryOf(List<Json> rows, {required bool delivery, String? userId}) {
    final subtotal = rows.fold<int>(0, (a, r) => a + ((r['lineTotal'] as num) * 100).round());
    final fee = delivery ? _db.map.feeCents(userId) : 0;
    final feeOriginal = delivery ? fee + 200 : 0;
    final discount = feeOriginal - fee;
    return {
      'subtotal': subtotal / 100,
      'deliveryFeeOriginal': feeOriginal / 100,
      'deliveryFee': fee / 100,
      'discount': discount / 100,
      'discountLabel': discount > 0 ? '1 desconto aplicado' : null,
      'total': (subtotal + fee) / 100,
    };
  }

  Json cartJson(String userId, {String deliveryType = 'deliver'}) {
    final notices = _refresh(userId);
    final lines = rows(userId);
    final coupon = _db.coupons.revalidate(userId, lines, summaryOf(lines, delivery: deliveryType == 'deliver', userId: userId));
    return {
      'lines': lines,
      'count': lines.fold<int>(0, (a, l) => a + (l['quantity'] as int)),
      'deliveryType': deliveryType,
      'summary': coupon.summary,
      'notices': [...notices, if (coupon.notice != null) coupon.notice!],
      'coupon': coupon.summary['coupon'],
      'cancellationFeePercent': _db.operation.fees['cancellationPercent'], // 017 FR-010, configurável na 025
      'pendingPayment': switch (_pendingOf(userId)) {
        final c? => {
            'orderId': c['orderId'],
            'method': 'pix',
            'expiresAt': (c['expiresAt'] as DateTime).toIso8601String(),
          },
        null => null,
      },
    };
  }

  // ------------------------------------------------------------------- cartões

  /// `DELETE /me/cards/{id}` (011-B): só do dono; senão 404 (mesma resposta).
  ApiResponse removeCard(String userId, String id) {
    final list = _cards[userId];
    final before = list?.length ?? 0;
    list?.removeWhere((c) => c['id'] == id);
    if ((list?.length ?? 0) == before) return _error(404, 'card_not_found', 'Cartão não encontrado.');
    return const ApiResponse(204, null);
  }

  ApiResponse cards(String userId) =>
      ApiResponse(200, {'items': [...?_cards[userId]], 'limit': cardLimit});

  var _cardSeq = 0;

  /// `POST /me/cards` (011-A): as mesmas regras do servidor (`server/lib/src/payments/card_brand.dart`).
  ApiResponse createCard(String userId, Json body) {
    Json f(String field, String rule) => {'field': field, 'rule': rule};
    final problems = <Json>[];
    final number = body['number'];
    final digits = number is String && number.length <= 32 ? CardFormat.clean(number) : null;
    if (number is! String) {
      problems.add(f('number', number == null ? 'required' : 'type'));
    } else if (digits == null || digits.length < 13 || digits.length > 19) {
      problems.add(f('number', 'format'));
    } else if (!CardFormat.luhn(digits)) {
      problems.add(f('number', 'luhn'));
    }
    final name = body['holderName'];
    final holder = name is String ? CardFormat.holder(name) : '';
    if (name is! String) {
      problems.add(f('holderName', name == null ? 'required' : 'type'));
    } else if (name.length > 40 || holder.length < 2 || holder.length > 26 || !_holderChars.hasMatch(holder)) {
      problems.add(f('holderName', 'format'));
    }
    final exp = body['expiry'];
    final m = exp is String ? _expiryPattern.firstMatch(exp) : null;
    if (exp is! String) {
      problems.add(f('expiry', exp == null ? 'required' : 'type'));
    } else if (m == null) {
      problems.add(f('expiry', 'format'));
    }
    final cvv = body['cvv'];
    if (cvv is! String || !RegExp(r'^[0-9]{3,4}$').hasMatch(cvv)) {
      problems.add(f('cvv', cvv == null ? 'required' : 'format'));
    }
    if (problems.isNotEmpty) return _validation(problems);
    final month = int.parse(m!.group(1)!);
    final year = 2000 + int.parse(m.group(2)!);
    final today = _db.now().toUtc().subtract(const Duration(hours: 3));
    final given = year * 12 + month;
    final current = today.year * 12 + today.month;
    if (given < current) return _validation([f('expiry', 'expired')]);
    if (given > current + 240) return _validation([f('expiry', 'too_far')]);
    final list = _cards.putIfAbsent(userId, () => []);
    if (list.length >= cardLimit) {
      return _error(422, 'card_limit', 'Você já tem $cardLimit cartões. Remova um para adicionar outro.');
    }
    final brand = CardFormat.brandOf(digits!).apiValue;
    final last4 = digits.substring(digits.length - 4);
    if (list.any((c) => c['brand'] == brand && c['last4'] == last4 && c['expiryMonth'] == month && c['expiryYear'] == year)) {
      return _error(409, 'card_duplicate', 'Este cartão já está cadastrado.');
    }
    final card = {
      'id': 'card_${++_cardSeq}',
      'brand': brand,
      'last4': last4,
      'holderName': holder,
      'expiryMonth': month,
      'expiryYear': year,
    };
    list.add(card);
    return ApiResponse(201, {...card});
  }

  static final _expiryPattern = RegExp(r'^(0[1-9]|1[0-2])/([0-9]{2})$');
  static final _holderChars = RegExp(r"^[A-Za-zÀ-ÖØ-öø-ÿ .'-]+$");

  // ------------------------------------------------------------------ checkout

  /// `POST /orders` 1.3.0 (sem `items`): pedido do carrinho, pago pelo banco simulado.
  ApiResponse checkout(String userId, Json body, String key, String requestHash) {
    final problems = [...MockValidation.orderBody(body, order: true), ...MockValidation.orderPayment(body)];
    if (problems.isNotEmpty) return _validation(problems);
    final payment = body['paymentMethod'] as String;
    if (!PaymentMethod.values.any((p) => p.apiValue == payment)) {
      return _error(422, 'invalid_payment_method', 'Forma de pagamento inválida. Use Pix, crédito ou débito.');
    }
    final isCard = payment != PaymentMethod.pix.apiValue;
    if (!isCard && body['card'] != null) return _validation([MockValidation.field('card', 'not_allowed')]);

    final previous = _db.idempotencyRecord(userId, key);
    if (previous != null) {
      if (previous.requestHash != requestHash) {
        return _error(422, 'idempotency_key_reused',
            'Esta tentativa de compra já foi usada com outro pedido. Revise o carrinho e tente de novo.');
      }
      return ApiResponse(201, withPix(_db.findOrder(previous.orderId)!), const {'idempotent-replayed': 'true'});
    }

    final pending = _pendingOf(userId);
    if (pending != null) {
      return _error(409, 'pending_payment',
          'Você tem um Pix aguardando pagamento. Pague ou desista dele antes de outro pedido.',
          {'orderId': pending['orderId']});
    }
    final lines = rows(userId);
    if (lines.isEmpty) return _error(400, 'empty_cart', 'Adicione ao menos um item.');
    final delivery = body['deliveryType'] == DeliveryType.deliver.apiValue;
    final address = body['address'] as Map?;
    if (delivery && address == null) return _error(422, 'address_required', 'Informe o endereço de entrega.');
    Json? card;
    if (isCard) {
      final cardBody = body['card'] as Map?;
      if (cardBody == null) {
        return _error(422, 'card_required', 'Escolha um cartão e informe o código de segurança.');
      }
      card = (_cards[userId] ?? const []).where((c) => c['id'] == cardBody['savedCardId']).firstOrNull;
      if (card == null) return _error(404, 'card_not_found', 'Cartão não encontrado.');
    }
    for (final l in lines) {
      if (l['isAvailable'] != true) {
        return _error(422, 'product_unavailable', '${l['name']} está indisponível no momento.');
      }
    }
    // 022-A (R6, R7): o cupom é revalidado; se saiu, o total mudou; reservado em outro pedido, recusa.
    final coupon = _db.coupons.revalidate(userId, lines, summaryOf(lines, delivery: delivery, userId: userId));
    if (coupon.notice != null) {
      return _error(409, 'total_changed', 'Os valores mudaram. Confira o total antes de pagar.',
          {'cart': cartJson(userId, deliveryType: body['deliveryType'] as String)..['notices'] = [coupon.notice]});
    }
    if (coupon.coupon != null && _db.coupons.reservedElsewhere(userId, coupon.coupon!)) {
      return _error(422, 'coupon_already_used', 'Você já usou este cupom.');
    }
    final summary = coupon.summary;
    final expected = body['expectedTotal'] as num?;
    if (expected != null && (expected * 100).round() != ((summary['total'] as num) * 100).round()) {
      return _error(409, 'total_changed', 'Os valores mudaram. Confira o total antes de pagar.',
          {'cart': cartJson(userId, deliveryType: body['deliveryType'] as String)});
    }

    // Banco simulado (research R4): recusa > estorna > todos aprovam > sorteio. No Pix (015), o
    // resultado é sorteado agora e só aplicado quando o banco "responde".
    final marks = [for (final l in lines) scenarios[l['productId']]];
    final decided = _decide(marks);
    final String status = isCard ? decided : 'pending';
    final String? reason = switch (status) {
      'declined' => declinedReason,
      'refunded' => refundedReason,
      _ => null,
    };
    final orderStatus = switch (status) {
      'approved' => OrderStatus.placed.apiValue,
      'pending' => OrderStatus.awaitingPayment.apiValue,
      _ => OrderStatus.notPaid.apiValue,
    };

    final order = _db.createOrder(
      userId: userId,
      deliveryType: body['deliveryType'] as String,
      address: address == null ? null : {'title': address['title'], 'line': address['line']},
      paymentMethod: payment,
      items: [
        for (final l in lines)
          {
            'productId': l['productId'],
            'name': l['name'],
            'size': l['size'],
            'quantity': l['quantity'],
            'unitPrice': l['unitPrice'],
            'customizationSummary': l['customizationSummary'],
          },
      ],
      summary: summary,
      idempotencyKey: key,
      requestHash: requestHash,
      status: orderStatus,
      // 027: custo do momento da compra (tamanho e adicionais), como `order_items.unit_cost`.
      costCents: lines.fold<int>(
          0,
          (a, l) => a +
              _db.monitoring.lineCost(l['productId'] as String, l['size'] as String, l['quantity'] as int,
                  (l['customization'] as Map?)?['extras'] as List?)),
      payment: {
        'attemptId': 'pay_${++_attemptSeq}',
        'method': payment,
        'status': status,
        'reason': reason,
        'cardBrand': card?['brand'],
        'cardLast4': card?['last4'],
      },
    );
    if (coupon.coupon != null) {
      _db.coupons.reserve(userId, coupon.coupon!, order['id'] as String);
      if (status == 'approved') _db.coupons.consume(order['id'] as String);
      if (status == 'declined' || status == 'refunded') _db.coupons.release(order['id'] as String);
    }
    if (status == 'approved') {
      final ordered = {for (final l in lines) l['lineId']};
      _lines[userId]?.removeWhere((l) => ordered.contains(l['lineId']));
    }
    if (!isCard) {
      _newCharge(order,
          attemptId: (order['payment'] as Json)['attemptId'] as String,
          outcome: decided,
          lineIds: [for (final l in lines) l['lineId'] as String]);
    }
    return ApiResponse(201, withPix(order));
  }

  String _decide(List<String?> marks) {
    if (marks.contains('always_decline')) return 'declined';
    if (marks.contains('refund_after_approval')) return 'refunded';
    if (marks.every((m) => m == 'always_approve') || random.nextDouble() < approvalRate) return 'approved';
    return 'declined';
  }

  // ---------------------------------------------------------------------- Pix

  /// Prazo do Pix (`PIX_EXPIRY_SECONDS` do servidor).
  Duration pixExpiry = const Duration(minutes: 10);

  /// Quando o banco simulado responde ao Pix. `null` = só pelo atalho de demonstração (a bateria
  /// de contrato usa assim, para o prazo vencer antes).
  Duration? pixSettleAfter = const Duration(seconds: 10);

  static const expiredReason = 'O Pix expirou. Nenhum valor foi cobrado.';
  static const cancelledReason = 'Pix cancelado. Nenhum valor foi cobrado.';

  /// Cobranças Pix, da mais antiga para a mais nova.
  late List<Json> _pix;
  var _pixSeq = 0;

  DateTime get _now => _db.now().toUtc();

  void _newCharge(Json order, {required String attemptId, required String outcome, required List<String> lineIds}) {
    final seq = ++_pixSeq;
    final txid = 'MOCK${seq.toString().padLeft(4, '0')}${_txidTail()}';
    final cents = (((order['summary'] as Json)['total'] as num) * 100).round();
    _pix.add({
      'orderId': order['id'],
      'userId': order['userId'],
      'attemptId': attemptId,
      'code': MockBrCode.build(cents, txid),
      'amountCents': cents,
      'status': 'awaiting',
      'outcome': outcome,
      'lineIds': lineIds,
      'settlesAt': pixSettleAfter == null ? null : _now.add(pixSettleAfter!),
      'expiresAt': _now.add(pixExpiry),
    });
  }

  String _txidTail() {
    const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    return String.fromCharCodes(List.generate(17, (_) => alphabet.codeUnitAt(random.nextInt(alphabet.length))));
  }

  Json? _latestCharge(String orderId) {
    for (final c in _pix.reversed) {
      if (c['orderId'] == orderId) return c;
    }
    return null;
  }

  Json? _pendingOf(String userId) {
    final now = _now;
    for (final c in _pix.reversed) {
      if (c['userId'] == userId && c['status'] == 'awaiting' && (c['expiresAt'] as DateTime).isAfter(now)) return c;
    }
    return null;
  }

  /// O pedido com a cobrança Pix mais recente (`Order.pix`), calculada na hora.
  Json withPix(Json order) {
    final charge = order['paymentMethod'] == PaymentMethod.pix.apiValue ? _latestCharge(order['id'] as String) : null;
    return {...order, 'pix': charge == null ? null : _pixJson(charge)};
  }

  Json _pixJson(Json c) {
    final status = c['status'] as String;
    final left = (c['expiresAt'] as DateTime).difference(_now).inMilliseconds;
    return {
      'orderId': c['orderId'],
      'status': status,
      'amount': (c['amountCents'] as int) / 100,
      'code': c['code'],
      'qr': MockBrCode.fakeMatrix(c['code'] as String),
      'expiresAt': (c['expiresAt'] as DateTime).toIso8601String(),
      'secondsLeft': status == 'awaiting' ? max(0, (left + 999) ~/ 1000) : 0,
      'isDemo': true,
    };
  }

  /// O `PixSettler` do servidor: aplica a resposta do banco e a expiração que venceram. O
  /// simulador roda isto antes de cada requisição (não tem tarefa de fundo).
  void tickPix() {
    for (final c in _pix) {
      _resolve(c);
      // 020 (015 T026): o aviso de 2 minutos, como o PixSettler.
      final expires = c['expiresAt'] as DateTime;
      final settles = c['settlesAt'] as DateTime?;
      if (c['status'] == 'awaiting' && expires.isAfter(_now) && !expires.isAfter(_now.add(const Duration(minutes: 2))) &&
          (settles == null || settles.isAfter(_now))) {
        _notifyExpiring(c);
      }
    }
  }

  void _resolve(Json c) {
    if (c['status'] != 'awaiting') return;
    final now = _now;
    final settles = c['settlesAt'] as DateTime?;
    final expires = c['expiresAt'] as DateTime;
    if (settles != null && !settles.isAfter(now) && settles.isBefore(expires)) {
      _settle(c);
    } else if (!expires.isAfter(now)) {
      _finish(c, 'expired', 'expired', expiredReason);
    }
  }

  void _settle(Json c) {
    switch (c['outcome']) {
      case 'approved':
        _finish(c, 'paid', 'approved', null, orderStatus: OrderStatus.placed.apiValue);
        final ordered = (c['lineIds'] as List).toSet();
        _lines[c['userId']]?.removeWhere((l) => ordered.contains(l['lineId']));
      case 'refunded':
        _finish(c, 'declined', 'refunded', refundedReason);
      default:
        _finish(c, 'declined', 'declined', declinedReason);
    }
  }

  void _finish(Json c, String status, String attemptStatus, String? reason, {String? orderStatus}) {
    c['status'] = status;
    final order = _db.findOrder(c['orderId'] as String)!;
    final payment = order['payment'] as Json;
    if (payment['attemptId'] == c['attemptId'] && payment['status'] == 'pending') {
      payment['status'] = attemptStatus;
      payment['reason'] = reason;
    }
    if (order['status'] == OrderStatus.awaitingPayment.apiValue) {
      order['status'] = orderStatus ?? OrderStatus.notPaid.apiValue;
    }
    final orderId = order['id'] as String;
    orderStatus == OrderStatus.placed.apiValue ? _db.coupons.consume(orderId) : _db.coupons.release(orderId);
    // 020: os mesmos avisos do servidor.
    if (orderStatus == OrderStatus.placed.apiValue) {
      _db.notifications.emit(order, 'order_confirmed');
      _db.documents.ensure(order); // 018: Pix aprovado → nota (como no servidor)
    }
    if (attemptStatus == 'refunded') {
      _db.notifications.emit(order, 'payment_refunded', amount: ((order['summary'] as Json)['total'] as num));
    }
  }

  /// Confere o caminho e o dono e devolve a cobrança mais recente (já com o que venceu aplicado).
  (ApiResponse?, Json?) _charge(String userId, String orderId) {
    final problems = MockValidation.pathId(orderId);
    if (problems.isNotEmpty) return (_validation(problems), null);
    final order = _db.findOrder(orderId);
    if (order == null || order['userId'] != userId) {
      return (_error(404, 'order_not_found', 'Pedido não encontrado.'), null);
    }
    final charge = _latestCharge(orderId);
    if (charge == null) return (_error(404, 'pix_not_found', 'Este pedido não tem Pix.'), null);
    _resolve(charge);
    return (null, charge);
  }

  ApiResponse getPix(String userId, String orderId) {
    final (error, charge) = _charge(userId, orderId);
    return error ?? ApiResponse(200, _pixJson(charge!));
  }

  ApiResponse renewPix(String userId, String orderId) {
    final (error, charge) = _charge(userId, orderId);
    if (error != null) return error;
    switch (charge!['status']) {
      case 'paid':
        return _alreadyPaid();
      case 'declined' || 'cancelled':
        return _error(409, 'pix_not_renewable', 'Este Pix não pode ser gerado de novo. Volte ao carrinho.');
      case 'awaiting':
        _finish(charge, 'cancelled', 'cancelled', cancelledReason);
    }
    final order = _db.findOrder(orderId)!;
    final marks = [for (final i in (order['items'] as List).cast<Json>()) scenarios[i['productId']]];
    final attemptId = 'pay_${++_attemptSeq}';
    order['payment'] = {
      'attemptId': attemptId,
      'method': PaymentMethod.pix.apiValue,
      'status': 'pending',
      'reason': null,
      'cardBrand': null,
      'cardLast4': null,
    };
    order['status'] = OrderStatus.awaitingPayment.apiValue;
    _newCharge(order, attemptId: attemptId, outcome: _decide(marks), lineIds: (charge['lineIds'] as List).cast());
    return ApiResponse(201, _pixJson(_pix.last));
  }

  ApiResponse cancelPix(String userId, String orderId) {
    final (error, charge) = _charge(userId, orderId);
    if (error != null) return error;
    if (charge!['status'] == 'paid') return _alreadyPaid();
    if (charge['status'] == 'awaiting') _finish(charge, 'cancelled', 'cancelled', cancelledReason);
    return ApiResponse(200, _pixJson(charge));
  }

  ApiResponse settlePix(String userId, String orderId, {required bool demoMode}) {
    if (!demoMode) return _error(403, 'demo_disabled', 'Operação de demonstração indisponível.');
    final (error, charge) = _charge(userId, orderId);
    if (error != null) return error;
    if (charge!['status'] != 'awaiting') {
      return _error(409, 'pix_not_awaiting', 'Este Pix não está mais aguardando pagamento.');
    }
    _settle(charge);
    return ApiResponse(200, _pixJson(charge));
  }

  /// `POST /demo/pix/{orderId}/expiring` (020): o aviso agora; Pix que não está aguardando → nada.
  ApiResponse expiringPix(String userId, String orderId, {required bool demoMode}) {
    if (!demoMode) return _error(403, 'demo_disabled', 'Operação de demonstração indisponível.');
    final (error, charge) = _charge(userId, orderId);
    if (error != null) return error;
    return ApiResponse(200, {'notified': _notifyExpiring(charge!)});
  }

  /// Uma vez por cobrança, só se ainda aguardando.
  bool _notifyExpiring(Json c) {
    if (c['status'] != 'awaiting' || c['expiringNotified'] == true) return false;
    c['expiringNotified'] = true;
    _db.notifications.emit(_db.findOrder(c['orderId'] as String)!, 'pix_expiring');
    return true;
  }

  static ApiResponse _alreadyPaid() => _error(409, 'pix_already_paid', 'Este Pix já foi pago.');

  // --------------------------------------------------------------------- comum

  static ApiResponse _quantityLimit() =>
      _error(422, 'quantity_limit', 'Cada item pode ter no máximo $maxQuantity unidades.');

  static ApiResponse _validation(List<Json> fields) =>
      _error(400, 'validation_error', 'Dados inválidos.', {'fields': fields});

  static ApiResponse _error(int status, String code, String message, [Json? details]) => ApiResponse(
        status,
        {
          'error': {'code': code, 'message': message, if (details != null) 'details': details},
        },
      );
}

/// BR Code do simulador (o mesmo formato do `server/lib/src/payments/br_code.dart`).
///
/// A matriz do QR aqui é **só de forma** (tamanho certo, quadrados de posição e bits do texto),
/// não um QR legível: o pacote `qr` fica só no servidor (015 research D-A), e os testes que usam o
/// simulador não leem o QR.
abstract final class MockBrCode {
  static String build(int amountCents, String txid) {
    String field(String id, String value) => '$id${value.length.toString().padLeft(2, '0')}$value';
    final amount = '${amountCents ~/ 100}.${(amountCents % 100).toString().padLeft(2, '0')}';
    final text = [
        field('00', '01'),
        field('26', field('00', 'br.gov.bcb.pix') + field('01', 'pix@coffeeshop.invalid')),
        field('52', '0000'),
        field('53', '986'),
        field('54', amount),
        field('58', 'BR'),
        field('59', 'COFFEE SHOP DEMONSTRACAO'),
        field('60', 'PALMAS'),
        field('62', field('05', txid)),
        '6304',
      ].join();
    return '$text${crc16(text)}';
  }

  /// CRC16-CCITT (0x1021, início 0xFFFF), 4 hexadecimais maiúsculos.
  static String crc16(String data) {
    var crc = 0xFFFF;
    for (final byte in utf8.encode(data)) {
      crc ^= byte << 8;
      for (var i = 0; i < 8; i++) {
        crc = (crc & 0x8000) != 0 ? ((crc << 1) ^ 0x1021) & 0xFFFF : (crc << 1) & 0xFFFF;
      }
    }
    return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
  }

  static Json fakeMatrix(String code) {
    const size = 33;
    final bytes = utf8.encode(code);
    bool finder(int x, int y) {
      for (final (ox, oy) in const [(0, 0), (size - 7, 0), (0, size - 7)]) {
        final dx = x - ox, dy = y - oy;
        if (dx >= 0 && dx < 7 && dy >= 0 && dy < 7) {
          return dx == 0 || dx == 6 || dy == 0 || dy == 6 || (dx >= 2 && dx <= 4 && dy >= 2 && dy <= 4);
        }
      }
      final i = y * size + x;
      return (bytes[i % bytes.length] >> (i % 8)) & 1 == 1;
    }

    return {
      'size': size,
      'rows': [
        for (var y = 0; y < size; y++) [for (var x = 0; x < size; x++) finder(x, y) ? '1' : '0'].join(),
      ],
    };
  }
}
