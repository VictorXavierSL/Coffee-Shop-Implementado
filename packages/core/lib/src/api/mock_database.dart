import 'dart:convert';
import 'dart:math';

import '../models/models.dart';
import 'api_client.dart';
import 'mock_accounts.dart';
import 'mock_admin.dart';
import 'mock_admin_operation.dart';
import 'mock_admin_people.dart';
import 'mock_admin_monitoring.dart';
import 'mock_courier.dart';
import 'mock_chat.dart';
import 'mock_cart.dart';
import 'mock_coupons.dart';
import 'mock_catalog.dart';
import 'mock_map.dart';
import 'mock_delivery.dart';
import 'mock_documents.dart';
import 'mock_notifications.dart';
import 'mock_privacy.dart';
import 'mock_ratings.dart';

/// "Banco de dados" em memória do simulador ([MockApiClient]), usado **só nos testes**.
///
/// Os dados seguem o contrato 1.0.0 e o seed base da 002 (spec 001, data-model.md, seção
/// "Dados de demonstração"): preços em R$, Palmas-TO, loja na Praça dos Girassóis.
class MockDatabase {
  MockDatabase({DateTime Function()? now, this.sessionTtl = const Duration(hours: 24)})
      : now = now ?? DateTime.now {
    reset();
  }

  /// Relógio injetável (os testes avançam o tempo sem esperar).
  DateTime Function() now;

  /// Validade do token (`SESSION_TTL_HOURS` no servidor; padrão 24 h).
  final Duration sessionTtl;

  /// Conta de demonstração.
  static const demoEmail = 'ana@coffee.dev';
  static const demoUsername = 'ana';
  static const demoPassword = '123456';
  static const googleEmail = 'bia.google@coffee.dev';
  static const appleEmail = 'caio.apple@coffee.dev';
  static const noAddressEmail = 'davi@coffee.dev';
  static const adminId = 'u_admin';
  static const adminEmail = 'admin@coffee.dev';

  /// Rotas e estado da onda 2 (contas, termos, endereço).
  late final MockAccounts accounts = MockAccounts(this);

  /// Grãos, avaliações, favoritos, indicação e busca da onda 3 (006 e 031).
  late final MockCatalog catalog = MockCatalog(this);

  /// Carrinho, cartões e checkout da onda 4 (007).
  late final MockCart cart = MockCart(this);

  /// Promoções e cupons (022-A).
  late final MockCoupons coupons = MockCoupons(this);

  /// Mapa de entrega (008).
  late final MockMap map = MockMap(this);

  /// Encerramento da entrega (016).
  late final MockDelivery delivery = MockDelivery(this);

  /// Comprovante e nota (018).
  late final MockDocuments documents = MockDocuments(this);

  /// Avaliações dos cafés e do pedido (019).
  late final MockRatings ratings = MockRatings(this);

  /// Notificações (020).
  late final MockNotifications notifications = MockNotifications(this);

  /// Baixar meus dados e excluir conta (021-B).
  late final MockPrivacy privacy = MockPrivacy(this);

  /// Painel de ADM, base (024).
  late final MockAdmin admin = MockAdmin(this);
  late final MockAdminOperation operation = MockAdminOperation(this); // 025
  late final MockAdminPeople people = MockAdminPeople(this); // 026
  late final MockAdminMonitoring monitoring = MockAdminMonitoring(this); // 027
  late final MockCourier couriers = MockCourier(this); // 028
  late final MockChat chat = MockChat(this); // 029

  /// Taxa de entrega em centavos: cheia R$ 7,00, cobrada R$ 5,00.
  static const deliveryFeeOriginalCents = 700;
  static const deliveryFeeCents = 500;

  /// Limite de tentativas de login (research R6/R11 da 001).
  static const maxFailedLogins = 5;
  static const lockDuration = Duration(minutes: 15);

  /// Validade da chave de idempotência do pedido.
  static const idempotencyTtl = Duration(hours: 24);

  static const courier = {'name': 'Carlos Lima', 'phone': '(63) 90000-0000'};

  final _random = Random.secure();

  late List<Json> users;
  late List<Json> products;
  late Map<String, Json> _orders;

  /// token → sessão (`userId`, `expiresAt`).
  late Map<String, _MockSession> _sessions;

  /// e-mail digitado (normalizado) → tentativas.
  late Map<String, _LoginAttempts> _attempts;

  /// `userId|chave` → registro de idempotência.
  late Map<String, _IdempotencyRecord> _idempotency;
  late int _orderSeq;

  // 025: o ADM cria e renomeia categorias.
  List<Json> categories = [
    {'id': 'machiato', 'name': 'Machiato'},
    {'id': 'latte', 'name': 'Latte'},
    {'id': 'americano', 'name': 'Americano'},
  ];

  /// Volta tudo ao seed (o `POST /demo/reset` usa isto).
  void reset() {
    // Contas do seed (005, 021-A, 014-A), as mesmas do servidor: Ana por senha; Bia (Google) e
    // Caio (Apple) sem senha; Davi sem endereço.
    Json user(String id, String name, String email, String username, String provider, bool password,
            String since, String? line) =>
        {
          'id': id,
          'name': name,
          'email': email,
          'username': username,
          'role': UserRole.cliente.apiValue,
          'passwordHash': password ? testHash(demoPassword) : null,
          'avatarUrl': null,
          'memberSince': since,
          'address': line == null ? null : {'title': 'Casa', 'line': line},
          'provider': provider,
          'emailConfirmed': true,
        };
    users = [
      user('u_1', 'Ana Souza', demoEmail, demoUsername, 'password', true, '2026-03-14T10:00:00Z',
          'Quadra 104 Norte, Alameda 5, Lote 10, Plano Diretor Norte, Palmas-TO'),
      user('u_bia', 'Bia Google', googleEmail, 'bia', 'google', false, '2026-06-01T10:00:00Z',
          'Quadra 12, Rua 1, Lote 5, Centro (Taquaralto), Palmas-TO'),
      user('u_caio', 'Caio Apple', appleEmail, 'caio', 'apple', false, '2026-07-01T10:00:00Z',
          'ACSU SO 20, Avenida NS 1, Lote 3, Plano Diretor Sul, Palmas-TO'),
      user('u_davi', 'Davi Sem Endereço', noAddressEmail, 'davi', 'password', true, '2026-11-01T10:00:00Z', null),
      // 024: conta ADM de demonstração (só entra com senha).
      {...user(adminId, 'Admin Coffee', adminEmail, 'admin', 'password', true, '2026-01-10T10:00:00Z', null), 'role': 'adm'},
      // 030: contas das inter telas de conta (senha 123456).
      {
        ...user('u_cliente_analise', 'Cliente Em Análise', 'cliente_analise@coffee.dev', 'cliente_analise', 'password', true,
            '2026-09-01T10:00:00Z', null),
        'status': 'under_review',
      },
      {
        ...user('u_cliente_bloqueado', 'Cliente Bloqueado', 'cliente_bloqueado@coffee.dev', 'cliente_bloqueado', 'password',
            true, '2026-09-01T10:00:00Z', null),
        'status': 'suspended',
        'statusReason': 'Uso indevido de cupons',
      },
      // 028: entregador de demonstração (só entra com senha).
      {...user('u_entregador', 'Carlos Lima', 'entregador@coffee.dev', 'entregador', 'password', true, '2026-08-01T10:00:00Z', null), 'role': 'entregador'},
    ];
    accounts.reset();
    products = _seedProducts();
    catalog.reset();
    cart.reset();
    delivery.reset();
    documents.reset();
    ratings.reset();
    notifications.reset();
    privacy.reset();
    admin.reset();
    monitoring.reset();
    couriers.reset();
    chat.reset();
    _orders = {for (final o in _seedOrders(now().toUtc())) o['id'] as String: o};
    for (final o in _orders.values) {
      MockDelivery.decorate(o, products);
      documents.ensure(o);
    }
    coupons.reset();
    _sessions = {};
    _attempts = {};
    _idempotency = {};
    _orderSeq = 1002; // o próximo é ord_1003, como no servidor
  }

  // ------------------------------------------------------------ usuários

  /// Hash de TESTE (FNV-1a com sal fixo) — o simulador não guarda a senha em texto puro,
  /// mas este hash não é seguro. O servidor real (002) usa bcrypt.
  static String testHash(String password) {
    var hash = 0x811c9dc5;
    for (final unit in utf8.encode('coffee-shop-test-salt:$password')) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return 'test\$${hash.toRadixString(16)}';
  }

  Json? findUserByEmail(String email) {
    for (final u in users) {
      if (u['email'] == email) return u;
    }
    return null;
  }

  /// Dados públicos do usuário (sem hash de senha).
  Json userJson(String id) {
    final u = users.firstWhere((u) => u['id'] == id);
    return {
      'id': u['id'],
      'name': u['name'],
      'email': u['email'],
      'username': u['username'],
      'role': u['role'],
      'avatarUrl': u['avatarUrl'],
      'memberSince': u['memberSince'],
      'address': u['address'],
      ...accounts.userExtras(id),
    };
  }

  /// Troca de senha pelo perfil (010): encerra as outras sessões; a atual continua.
  void revokeOtherSessions(String userId, String keep) =>
      _sessions.removeWhere((token, s) => s.userId == userId && token != keep);

  /// `GET /me/orders` (010): mais novo primeiro, cursor `createdAt|id`, 10 por vez (1–20).
  ApiResponse orderHistory(String userId, Map<String, String> query) {
    final problems = <Map<String, String>>[];
    var limit = 10;
    if (query['limit'] != null) {
      final l = int.tryParse(query['limit']!);
      if (l == null || l < 1 || l > 20) {
        problems.add({'field': 'limit', 'rule': 'range'});
      } else {
        limit = l;
      }
    }
    ({DateTime at, String id})? cursor;
    if (query['cursor'] != null) {
      cursor = decodeCursor(query['cursor']!);
      if (cursor == null) problems.add({'field': 'cursor', 'rule': 'format'});
    }
    for (final k in query.keys) {
      if (k != 'limit' && k != 'cursor') problems.add({'field': k, 'rule': 'unknown'});
    }
    if (problems.isNotEmpty) {
      return ApiResponse(400, {
        'error': {'code': 'validation_error', 'message': 'Confira os campos destacados.', 'details': {'fields': problems}},
      });
    }
    int seqOf(String id) => int.tryParse(id.replaceFirst('ord_', '')) ?? 0;
    int compare(Json a, Json b) {
      final byDate = DateTime.parse(b['createdAt'] as String).compareTo(DateTime.parse(a['createdAt'] as String));
      return byDate != 0 ? byDate : seqOf(b['id'] as String).compareTo(seqOf(a['id'] as String));
    }

    final all = _orders.values.where((o) => o['userId'] == userId).toList()..sort(compare);
    final after = cursor == null
        ? all
        : all.where((o) {
            final at = DateTime.parse(o['createdAt'] as String);
            return at.isBefore(cursor!.at) || (at == cursor.at && seqOf(o['id'] as String) < seqOf(cursor.id));
          }).toList();
    final page = after.take(limit).toList();
    return ApiResponse(200, {
      'items': [for (final o in page) _summary(o)],
      'nextCursor': after.length > limit
          ? base64Url
              .encode(utf8.encode('${DateTime.parse(page.last['createdAt'] as String).microsecondsSinceEpoch}|${page.last['id']}'))
              .replaceAll('=', '')
          : null,
    });
  }

  /// Cursor opaco `micros|id` (010; também nas listas do ADM, 024).
  static String encodeCursor(DateTime at, String id) =>
      base64Url.encode(utf8.encode('${at.toUtc().microsecondsSinceEpoch}|$id')).replaceAll('=', '');

  static ({DateTime at, String id})? decodeCursor(String raw) {
    if (raw.length > 120) return null;
    try {
      final parts = utf8.decode(base64Url.decode(base64Url.normalize(raw))).split('|');
      if (parts.length != 2 || !RegExp(r'^[a-z0-9_]{1,40}$').hasMatch(parts[1])) return null;
      return (at: DateTime.fromMicrosecondsSinceEpoch(int.parse(parts[0]), isUtc: true), id: parts[1]);
    } on FormatException {
      return null;
    }
  }

  /// "Caffe Mocha M ×2 + 1 item" (010, US3).
  static Json _summary(Json o) {
    final items = (o['items'] as List).cast<Json>();
    final first = items.isEmpty ? '' : '${items.first['name']} ${items.first['size']} ×${items.first['quantity']}';
    final more = items.length - 1;
    final id = o['id'] as String;
    final payment = o['payment'] as Json?;
    return {
      'id': id,
      'number': id.startsWith('ord_') ? id.substring(4) : id,
      'createdAt': o['createdAt'],
      'status': o['status'],
      'itemsSummary': more <= 0 ? first : '$first + $more ${more == 1 ? 'item' : 'itens'}',
      'itemCount': items.fold<int>(0, (s, i) => s + (i['quantity'] as int)),
      'total': (o['summary'] as Json)['total'],
      'paymentMethod': o['paymentMethod'],
      'cardLast4': o['paymentMethod'] == 'pix' ? null : payment?['cardLast4'],
    };
  }

  /// Troca de senha (005 R7): encerra todas as sessões da conta.
  void revokeAllSessions(String userId) => _sessions.removeWhere((_, s) => s.userId == userId);

  // ------------------------------------------------------------- sessões

  /// Cria a sessão com token aleatório (32 bytes, base64url) e validade.
  ({String token, DateTime expiresAt}) issueSession(String userId) {
    final bytes = List<int>.generate(32, (_) => _random.nextInt(256));
    final token = base64Url.encode(bytes).replaceAll('=', '');
    final expiresAt = now().toUtc().add(sessionTtl);
    _sessions[token] = _MockSession(userId, expiresAt);
    // 026 R7: último acesso.
    users.where((u) => u['id'] == userId).firstOrNull?['lastLoginAt'] = now().toUtc().toIso8601String();
    return (token: token, expiresAt: expiresAt);
  }

  /// Dono do token, ou `null` se ausente, desconhecido ou vencido.
  String? userForToken(String token) {
    final session = _sessions[token];
    if (session == null) return null;
    if (!now().toUtc().isBefore(session.expiresAt)) {
      _sessions.remove(token);
      return null;
    }
    return session.userId;
  }

  void revokeToken(String token) => _sessions.remove(token);

  // --------------------------------------------------- limite de tentativas

  /// Segundos de bloqueio restantes para o e-mail digitado, ou `null` se liberado.
  int? lockedFor(String email) {
    final a = _attempts[email];
    final until = a?.lockedUntil;
    if (until == null) return null;
    final left = until.difference(now().toUtc());
    if (left <= Duration.zero) {
      _attempts.remove(email); // fim do bloqueio zera o contador
      return null;
    }
    return (left.inMilliseconds / 1000).ceil();
  }

  /// 026: o ADM zera o bloqueio por tentativas da conta.
  void unlock(String key) => _attempts.remove(key);

  /// 026: a chave está bloqueada agora?
  bool isLocked(String key) => _attempts[key]?.lockedUntil?.isAfter(now().toUtc()) ?? false;

  /// Registra uma falha; devolve `true` se esta falha bloqueou.
  bool registerFailure(String email) {
    final a = _attempts.putIfAbsent(email, _LoginAttempts.new);
    a.count++;
    if (a.count >= maxFailedLogins) {
      a.lockedUntil = now().toUtc().add(lockDuration);
      return true;
    }
    return false;
  }

  void clearFailures(String email) => _attempts.remove(email);

  // ------------------------------------------------------------- catálogo

  Json? findProduct(String id) {
    for (final p in products) {
      if (p['id'] == id) return p;
    }
    return null;
  }

  // -------------------------------------------------------------- pedidos

  Json? findOrder(String id) => _orders[id];

  /// Todos os pedidos (a varredura dos prazos, 016).
  Iterable<Json> get allOrdersRaw => _orders.values;

  static ApiResponse validation(List<Json> fields) => ApiResponse(400, {
        'error': {'code': 'validation_error', 'message': 'Dados inválidos.', 'details': {'fields': fields}},
      });

  /// Pedidos pagos (contagem dos mais pedidos e indicação do dia): os não pagos da 1.3.0 ficam fora.
  Iterable<Json> get allOrders =>
      _orders.values.where((o) => OrderStatus.fromApi(o['status'] as String).isConfirmed);

  /// Pedidos do cliente (usado pelos testes de idempotência).
  List<Json> ordersOf(String userId) =>
      _orders.values.where((o) => o['userId'] == userId).toList();

  ({String requestHash, String orderId})? idempotencyRecord(String userId, String key) {
    final record = _idempotency['$userId|$key'];
    if (record == null) return null;
    if (now().toUtc().difference(record.createdAt) > idempotencyTtl) {
      _idempotency.remove('$userId|$key');
      return null;
    }
    return (requestHash: record.requestHash, orderId: record.orderId);
  }

  Json createOrder({
    required String userId,
    required String deliveryType,
    required String paymentMethod,
    required List<Json> items,
    required Json summary,
    required String idempotencyKey,
    required String requestHash,
    Json? address,
    String? status,
    int? costCents,
    Json? payment,
  }) {
    final id = 'ord_${++_orderSeq}';
    final isDelivery = deliveryType == DeliveryType.deliver.apiValue;
    final order = <String, dynamic>{
      'id': id,
      'userId': userId,
      'status': status ?? OrderStatus.placed.apiValue,
      'deliveryType': deliveryType,
      'address': isDelivery ? address : null,
      'paymentMethod': paymentMethod,
      'items': items,
      'summary': summary,
      'createdAt': now().toUtc().toIso8601String(),
      'estimatedMinutes': isDelivery ? 10 : 5,
      // 025 FR-005: a taxa de cancelamento do momento da compra (como `orders.cancellation_fee_percent`).
      'cancellationFeePercent': operation.fees['cancellationPercent'],
      'courier': isDelivery ? courier : null,
      // Corpo antigo (1.2.0): pago na hora, sem banco (007 R8).
      'payment': payment ??
          {
            'attemptId': 'pay_$id',
            'method': paymentMethod,
            'status': 'approved',
            'reason': null,
            'cardBrand': null,
            'cardLast4': null,
          },
    };
    MockDelivery.decorate(order, products);
    // 020: "Pedido confirmado" ou "O valor de R$ X foi estornado" (antes da nota, como no servidor).
    if (order['status'] == OrderStatus.placed.apiValue) notifications.emit(order, 'order_confirmed');
    if ((order['payment'] as Json)['status'] == 'refunded') {
      notifications.emit(order, 'payment_refunded', amount: (summary['total'] as num));
    }
    documents.ensure(order);
    // Pedido e chave gravados juntos (no servidor, na mesma transação — research R11 L1).
    monitoring.onOrderCreated(order, costCents: costCents); // 027: custo e bairro do momento da compra
    _orders[id] = order;
    _idempotency['$userId|$idempotencyKey'] =
        _IdempotencyRecord(requestHash, id, now().toUtc());
    return order;
  }

  /// Avança uma etapa (só pelo `POST /demo/orders/{id}/advance`; leitura nunca avança).
  /// deliver: placed → preparing → on_the_way → delivered; pick_up pula on_the_way.
  /// Em delivered, devolve o pedido igual (idempotente).
  Json advanceOrder(Json order) => delivery.advance(order);

  // ------------------------------------------------------------------ seed

  static List<Json> _sizes(int s, int m, int l) => [
        {'code': 'S', 'price': s / 100, 'ml': 150},
        {'code': 'M', 'price': m / 100, 'ml': 250},
        {'code': 'L', 'price': l / 100, 'ml': 350},
      ];

  /// Pedidos do seed, iguais aos do servidor: o histórico da Ana (ord_1001 e ord_1002) e os
  /// dos clientes de demonstração das avaliações (ord_0901–ord_0906, retirada; 006 data-model).
  static List<Json> _seedOrders(DateTime now) {
    Json item(String id, String name, String size, int qty, int cents) =>
        {'productId': id, 'name': name, 'size': size, 'quantity': qty, 'unitPrice': cents / 100};
    Json order(String id, String user, String at, List<Json> items,
        {bool deliver = false, String status = 'completed', String? payment}) {
      final subtotal = items.fold<int>(0, (a, i) => a + ((i['unitPrice'] as num) * 100).round() * (i['quantity'] as int));
      final fee = deliver ? deliveryFeeCents : 0;
      final original = deliver ? deliveryFeeOriginalCents : 0;
      return {
        'id': id,
        'userId': user,
        'status': status,
        'deliveryType': deliver ? DeliveryType.deliver.apiValue : DeliveryType.pickUp.apiValue,
        'address': deliver
            ? {'title': 'Casa', 'line': 'Quadra 104 Norte, Alameda 5, Lote 10, Plano Diretor Norte, Palmas-TO'}
            : null,
        'paymentMethod': payment ?? (deliver ? 'pix' : 'debit'),
        'items': items,
        'summary': {
          'subtotal': subtotal / 100,
          'deliveryFeeOriginal': original / 100,
          'deliveryFee': fee / 100,
          'discount': (original - fee) / 100,
          'discountLabel': original > fee ? '1 desconto aplicado' : null,
          'total': (subtotal + fee) / 100,
        },
        'createdAt': at,
        'estimatedMinutes': 0,
        'courier': deliver ? courier : null,
        'payment': {
          'attemptId': 'pay_$id',
          'method': payment ?? (deliver ? 'pix' : 'debit'),
          'status': 'approved',
          'reason': null,
          'cardBrand': null,
          'cardLast4': null,
        },
      };
    }

    const mocha = 'p_caffe_mocha', flat = 'p_flat_white', fusi = 'p_mocha_fusi';
    const panna = 'p_caffe_panna', caramel = 'p_caramel_machiato', americano = 'p_americano';
    return [
      order('ord_0901', 'u_r1', '2026-11-05T14:00:00Z',
          [item(mocha, 'Caffe Mocha', 'M', 2, 1490), item(flat, 'Flat White', 'M', 1, 1290)]),
      order('ord_0902', 'u_r1', '2026-11-08T16:00:00Z',
          [item(caramel, 'Caramel Machiato', 'M', 1, 1590), item(panna, 'Caffe Panna', 'M', 1, 1590)]),
      order('ord_0903', 'u_r2', '2026-11-06T09:30:00Z', [
        item(mocha, 'Caffe Mocha', 'L', 1, 1790),
        item(americano, 'Americano', 'M', 2, 990),
        item(flat, 'Flat White', 'M', 1, 1290),
      ]),
      order('ord_0904', 'u_r3', '2026-11-07T17:15:00Z', [
        item(fusi, 'Mocha Fusi', 'M', 1, 1890),
        item(panna, 'Caffe Panna', 'S', 1, 1390),
        item(mocha, 'Caffe Mocha', 'M', 1, 1490),
        item(caramel, 'Caramel Machiato', 'M', 1, 1590),
      ]),
      order('ord_0905', 'u_r4', '2026-11-09T10:45:00Z', [
        item(flat, 'Flat White', 'M', 2, 1290),
        item(caramel, 'Caramel Machiato', 'L', 1, 1890),
        item(fusi, 'Mocha Fusi', 'M', 1, 1890),
        item(americano, 'Americano', 'L', 1, 1290),
      ]),
      order('ord_0906', 'u_r5', '2026-11-09T19:20:00Z', [
        item(panna, 'Caffe Panna', 'M', 1, 1590),
        item(fusi, 'Mocha Fusi', 'L', 1, 2190),
        item(mocha, 'Caffe Mocha', 'S', 1, 1290),
        item(americano, 'Americano', 'M', 1, 990),
      ]),
      order('ord_1001', 'u_1', '2026-11-20T15:30:00Z', [item(mocha, 'Caffe Mocha', 'M', 2, 1490)], deliver: true),
      order('ord_1002', 'u_1', '2026-11-25T09:10:00Z', [item(americano, 'Americano', 'M', 1, 990)]),
      // 024 FR-009: pedidos do dia para os índices do Painel de ADM (iguais aos do servidor).
      for (final t in [
        ('ord_0951', 'u_r1', 'preparing', 'credit', item(mocha, 'Caffe Mocha', 'M', 2, 1490), 15),
        ('ord_0952', 'u_r2', 'placed', 'pix', item(americano, 'Americano', 'M', 1, 990), 10),
        ('ord_0953', 'u_r3', 'ready_for_pickup', 'debit', item(flat, 'Flat White', 'M', 1, 1290), 5),
      ])
        order(t.$1, t.$2, now.subtract(Duration(minutes: t.$6)).toIso8601String(), [t.$5], status: t.$3, payment: t.$4),
      // 028: entregas esperando o entregador, de clientes de demonstração (Pedro e Luana) nos endereços
      // da Bia (Taquaralto) e do Caio (Plano Diretor Sul), como no servidor.
      for (final t in [
        ('ord_0961', 'u_r4', item(mocha, 'Caffe Mocha', 'M', 2, 1490), 12, 'Quadra 12, Rua 1, Lote 5, Centro (Taquaralto), Palmas-TO'),
        ('ord_0962', 'u_r5', item(americano, 'Americano', 'M', 1, 990), 6, 'ACSU SO 20, Avenida NS 1, Lote 3, Plano Diretor Sul, Palmas-TO'),
      ])
        {
          ...order(t.$1, t.$2, now.subtract(Duration(minutes: t.$4)).toIso8601String(), [t.$3],
              deliver: true, status: 'awaiting_courier'),
          'address': {'title': 'Casa', 'line': t.$5},
          'courier': null,
        },
    ];
  }

  static List<Json> _seedProducts() => [
        {
          'id': 'p_caffe_mocha',
          'beanId': 'bean_cerrado',
          'profile': {'bitterness': 3.5, 'sweetness': 3.0, 'acidity': 1.0, 'body': 4.5},
          'name': 'Caffe Mocha',
          'subtitle': 'Espuma cremosa',
          'description': 'Espresso com chocolate e leite vaporizado, coberto por uma espuma '
              'cremosa e acabamento em latte art.',
          'categoryId': 'latte',
          'imageUrl': 'assets/images/coffee_1.png',
          'sizes': _sizes(1290, 1490, 1790),
          'features': ['fast_delivery', 'quality_bean', 'extra_milk'],
          'isAvailable': true,
        },
        {
          'id': 'p_flat_white',
          'beanId': 'bean_sul_minas',
          'profile': {'bitterness': 3.0, 'sweetness': 1.5, 'acidity': 2.0, 'body': 3.5},
          'name': 'Flat White',
          'subtitle': 'Espresso',
          'description': 'Espresso duplo com uma fina camada de leite vaporizado e microespuma aveludada.',
          'categoryId': 'latte',
          'imageUrl': 'assets/images/coffee_2.png',
          'sizes': _sizes(1090, 1290, 1590),
          'features': ['fast_delivery', 'quality_bean'],
          'isAvailable': true,
        },
        {
          'id': 'p_mocha_fusi',
          'beanId': 'bean_mogiana',
          'profile': {'bitterness': 4.0, 'sweetness': 2.5, 'acidity': 1.0, 'body': 4.0},
          'name': 'Mocha Fusi',
          'subtitle': 'Gelado ou quente',
          'description': 'Fusão de espresso, chocolate meio amargo e leite, servido quente ou gelado.',
          'categoryId': 'machiato',
          'imageUrl': 'assets/images/coffee_3.png',
          'sizes': _sizes(1690, 1890, 2190),
          'features': ['quality_bean', 'extra_milk'],
          'isAvailable': true,
        },
        {
          'id': 'p_caffe_panna',
          'beanId': 'bean_conilon',
          'profile': {'bitterness': 4.5, 'sweetness': 3.5, 'acidity': 0.5, 'body': 4.0},
          'name': 'Caffe Panna',
          'subtitle': 'Com chantilly',
          'description': 'Espresso coberto com chantilly fresco — doce, intenso e cremoso.',
          'categoryId': 'americano',
          'imageUrl': 'assets/images/coffee_4.png',
          'sizes': _sizes(1390, 1590, 1890),
          'features': ['fast_delivery', 'extra_milk'],
          'isAvailable': true,
        },
        {
          'id': 'p_caramel_machiato',
          'beanId': 'bean_chapada',
          'profile': {'bitterness': 2.0, 'sweetness': 4.5, 'acidity': 1.5, 'body': 3.0},
          'name': 'Caramel Machiato',
          'subtitle': 'Calda de caramelo',
          'description': 'Leite vaporizado com baunilha, marcado com espresso e finalizado com calda de caramelo.',
          'categoryId': 'machiato',
          'imageUrl': 'assets/images/coffee_1.png',
          'sizes': _sizes(1390, 1590, 1890),
          'features': ['quality_bean', 'extra_milk'],
          'isAvailable': true,
        },
        {
          'id': 'p_americano',
          'beanId': 'bean_conilon',
          'profile': {'bitterness': 4.0, 'sweetness': 0.0, 'acidity': 2.5, 'body': 3.0},
          'name': 'Americano',
          'subtitle': 'Café longo',
          'description': 'Espresso diluído em água quente: encorpado, aromático e sem leite.',
          'categoryId': 'americano',
          'imageUrl': 'assets/images/coffee_2.png',
          'sizes': _sizes(790, 990, 1290),
          'features': ['fast_delivery', 'quality_bean'],
          'isAvailable': true,
        },
        {
          'id': 'p_iced_latte',
          'beanId': 'bean_sul_minas',
          'profile': {'bitterness': 2.5, 'sweetness': 2.0, 'acidity': null, 'body': 2.5},
          'name': 'Iced Latte',
          'subtitle': 'Com leite de aveia',
          'description': 'Espresso sobre gelo com leite de aveia cremoso.',
          'categoryId': 'latte',
          'imageUrl': 'assets/images/coffee_3.png',
          'sizes': _sizes(1190, 1390, 1690),
          'features': ['extra_milk'],
          'isAvailable': false,
        },
      ];
}

class _MockSession {
  _MockSession(this.userId, this.expiresAt);
  final String userId;
  final DateTime expiresAt;
}

class _LoginAttempts {
  int count = 0;
  DateTime? lockedUntil;
}

class _IdempotencyRecord {
  _IdempotencyRecord(this.requestHash, this.orderId, this.createdAt);
  final String requestHash;
  final String orderId;
  final DateTime createdAt;
}
