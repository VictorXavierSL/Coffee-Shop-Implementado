import '../models/models.dart';
import 'api_client.dart';
import 'mock_database.dart';
import 'mock_validation.dart';

/// Cupons e promoções do simulador (022-A): as mesmas regras do servidor
/// (`server/lib/src/coupons/`), em memória. Datas relativas ao `reset`, como no seed.
class MockCoupons {
  MockCoupons(this._db);

  final MockDatabase _db;

  static const maxAttempts = 10;
  static const attemptWindow = Duration(hours: 1);
  static const lockTime = Duration(minutes: 15);
  static const leve2Products = ['p_caffe_mocha', 'p_flat_white'];
  static const welcomeUsers = ['u_bia', 'u_caio', 'u_davi'];

  late List<Json> coupons;
  late List<Json> promotions;

  /// conta → cupom → linha da carteira (`origin`, `status`, `uses`, `reservedOrderId`, `expiresAt`).
  late Map<String, Map<String, Json>> _wallet;
  late Map<String, String> _cartCoupon;
  late Map<String, List<DateTime>> _attempts;

  DateTime get _now => _db.now().toUtc();

  void reset() {
    final now = _now;
    Json c(String id, String code, String kind, int value, int? min, Duration starts, Duration ends,
            {bool public = true, bool firstOrder = false, required String rule, List<String> products = const []}) =>
        {
          'id': id,
          'code': code,
          'kind': kind,
          'valueCents': value * 100,
          'minCents': min == null ? null : min * 100,
          'startsAt': now.add(starts),
          'endsAt': now.add(ends),
          'isPublic': public,
          'firstOrderOnly': firstOrder,
          'rule': rule,
          'products': products,
        };
    const month = Duration(days: 30);
    const year = Duration(days: 365);
    coupons = [
      c('cp_cafe10', 'CAFE10', 'percent', 10, 20, -month, year, rule: r'10% nos produtos em pedidos a partir de R$ 20,00'),
      c('cp_menos5', 'MENOS5', 'fixed', 5, null, -month, year, rule: r'R$ 5,00 de desconto nos produtos'),
      c('cp_leve2', 'LEVE2', 'percent', 50, null, -month, year,
          rule: '50% no Caffe Mocha e no Flat White', products: leve2Products),
      c('cp_vencido', 'VENCIDO', 'percent', 15, null, -month, const Duration(days: -1),
          rule: '15% nos produtos (terminou ontem)'),
      c('cp_embreve', 'EMBREVE', 'percent', 15, null, const Duration(days: 7), const Duration(days: 60),
          rule: '15% nos produtos (começa daqui a 7 dias)'),
      c('cp_bemvindo10', 'BEMVINDO10', 'percent', 10, null, -month, const Duration(days: 365 * 70),
          public: false, firstOrder: true, rule: '10% no primeiro pedido'),
    ];
    promotions = [
      {
        'id': 'promo_bogo',
        'tag': 'Promo',
        'title': 'Leve 2, pague 1',
        'imageUrl': 'assets/images/banner.png',
        'rule': '50% no Caffe Mocha e no Flat White com o cupom LEVE2',
        'startsAt': now.subtract(month),
        'endsAt': now.add(year),
        'couponId': 'cp_leve2',
      },
      {
        'id': 'promo_cafe10',
        'tag': 'Cupom',
        'title': '10% para o seu café',
        'imageUrl': null,
        'rule': r'10% nos produtos em pedidos a partir de R$ 20,00 com o cupom CAFE10',
        'startsAt': now.subtract(month),
        'endsAt': now.add(year),
        'couponId': 'cp_cafe10',
      },
    ];
    _wallet = {};
    _cartCoupon = {};
    _attempts = {};
    for (final u in welcomeUsers) {
      welcome(u);
    }
    // 025 R4: o CAFE10 já foi usado por um cliente de demonstração (fica travado no ADM).
    _wallet['u_r1'] = {
      'cp_cafe10': {'couponId': 'cp_cafe10', 'origin': 'applied', 'status': 'used', 'uses': 1, 'expiresAt': null},
    };
  }

  // ---------------------------------------------------------------- consultas

  Json? _byCode(String userId, String code) => _visible(userId, coupons.where((c) => c['code'] == code).firstOrNull);
  Json? _byId(String userId, String id) => _visible(userId, coupons.where((c) => c['id'] == id).firstOrNull);

  /// Privado fora da carteira = não existe (não revela que existe).
  Json? _visible(String userId, Json? c) =>
      c == null || c['isPublic'] == true || _walletOf(userId, c) != null ? c : null;

  Json? _walletOf(String userId, Json c) => _wallet[userId]?[c['id']];

  /// 021-B.
  List<Json> walletOf(String userId) => [...?_wallet[userId]?.values];

  /// 025: usos aprovados do cupom em todas as contas (cupom usado fica travado no ADM).
  int usesOf(String couponId) =>
      _wallet.values.fold<int>(0, (sum, w) => sum + ((w[couponId]?['uses'] as int?) ?? 0));
  void forgetUser(String userId) {
    _wallet.remove(userId);
    _cartCoupon.remove(userId);
    _attempts.remove(userId);
  }

  DateTime _expiresAt(String userId, Json c) =>
      (_walletOf(userId, c)?['expiresAt'] as DateTime?) ?? c['endsAt'] as DateTime;

  static int _cents(Object? money) => ((money as num) * 100).round();

  String? _check(String userId, Json c, List<Json> lines) {
    final now = _now;
    if (now.isBefore(c['startsAt'] as DateTime)) return 'coupon_not_started';
    if (now.isAfter(_expiresAt(userId, c))) return 'coupon_expired';
    if (((_walletOf(userId, c)?['uses'] as int?) ?? 0) >= 1) return 'coupon_already_used';
    if (c['firstOrderOnly'] == true &&
        _db.ordersOf(userId).any((o) => OrderStatus.fromApi(o['status'] as String).isConfirmed)) {
      return 'coupon_already_used';
    }
    if (_restricted(c) && _base(lines, c) == 0) return 'coupon_no_products';
    final subtotal = lines.fold<int>(0, (s, l) => s + _cents(l['lineTotal']));
    final min = c['minCents'] as int?;
    if (min != null && subtotal < min) return 'coupon_min_not_met';
    return null;
  }

  /// 025: um item participa se atende a cada grupo marcado (produto, tipo e tamanho); grupo
  /// vazio = sem restrição.
  bool _restricted(Json c) => [c['products'], c['categories'], c['sizes']].any((g) => (g as List?)?.isNotEmpty ?? false);

  bool _participates(Json c, Json line) {
    final products = (c['products'] as List?) ?? const [];
    final categories = (c['categories'] as List?) ?? const [];
    final sizes = (c['sizes'] as List?) ?? const [];
    final category = _db.products.where((p) => p['id'] == line['productId']).firstOrNull?['categoryId'];
    return (products.isEmpty || products.contains(line['productId'])) &&
        (categories.isEmpty || categories.contains(category)) &&
        (sizes.isEmpty || sizes.contains(line['size']));
  }

  int _base(List<Json> lines, Json c) => lines
      .where((l) => _participates(c, l))
      .fold<int>(0, (s, l) => s + _cents(l['lineTotal']));

  static String _brl(int cents) => '${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')}';

  static String _message(String code, Json? c) => switch (code) {
        'coupon_not_started' => 'Este cupom vale a partir de ${_day(c!['startsAt'] as DateTime)}.',
        'coupon_expired' => 'Este cupom expirou.',
        'coupon_already_used' => 'Você já usou este cupom.',
        'coupon_no_products' => 'Nenhum café do carrinho participa deste cupom.',
        'coupon_min_not_met' => 'Este cupom vale para pedidos a partir de R\$ ${_brl(c!['minCents'] as int)}.',
        _ => 'Cupom não encontrado.',
      };

  static String _removed(String code, Json c) => 'O cupom ${c['code']} saiu: ${switch (code) {
        'coupon_min_not_met' => 'o pedido ficou abaixo de R\$ ${_brl(c['minCents'] as int)}.',
        'coupon_no_products' => 'nenhum café do carrinho participa dele.',
        'coupon_expired' => 'ele expirou.',
        'coupon_already_used' => 'ele já foi usado.',
        _ => 'ele não vale mais.',
      }}';

  static String _day(DateTime utc) {
    final l = utc.subtract(const Duration(hours: 3));
    return '${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')}';
  }

  static ApiResponse _reject(String code, Json? c) => ApiResponse(422, {
        'error': {'code': code, 'message': _message(code, c)},
      });

  /// Código digitado → `CAFE10` (aparado, sem espaços, maiúsculas) ou `null`.
  static String? normalize(Object? raw) {
    if (raw is! String || raw.length > 40) return null;
    final code = raw.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    return RegExp(r'^[A-Z0-9]{4,20}$').hasMatch(code) ? code : null;
  }

  // ---------------------------------------------------------------- resumo

  /// Desconto sobre o resumo: só nos produtos, nunca na taxa, total nunca abaixo de R$ 1,00.
  Json _priced(Json c, List<Json> lines, Json summary) {
    final subtotal = _cents(summary['subtotal']);
    final fee = _cents(summary['deliveryFee']);
    final base = _base(lines, c);
    final value = c['valueCents'] as int;
    var d = c['kind'] == 'percent' ? (base * value / 10000).round() : value;
    if (d > base) d = base;
    final total = subtotal + fee - d;
    if (total < 100) d -= 100 - total;
    if (d < 0) d = 0;
    return {
      ...summary,
      'total': (subtotal + fee - d) / 100,
      'coupon': {'code': c['code'], 'amount': d / 100, 'label': 'Desconto (${c['code']})'},
    };
  }

  /// Revalidação de toda resposta `Cart` (R6).
  ({Json summary, Json? notice, Json? coupon}) revalidate(String userId, List<Json> lines, Json summary) {
    final id = _cartCoupon[userId];
    if (id == null) return (summary: summary, notice: null, coupon: null);
    final c = _byId(userId, id);
    final reason = c == null ? 'coupon_not_found' : _check(userId, c, lines);
    if (reason == null) return (summary: _priced(c!, lines, summary), notice: null, coupon: c);
    _cartCoupon.remove(userId);
    return (
      summary: summary,
      notice: c == null ? null : {'code': 'coupon_removed', 'message': _removed(reason, c)},
      coupon: null,
    );
  }

  // ------------------------------------------------------------------- rotas

  ApiResponse promotionsOf(String userId) {
    final now = _now;
    return ApiResponse(200, {
      'items': [
        for (final p in promotions)
          if (!now.isBefore(p['startsAt'] as DateTime) && now.isBefore(p['endsAt'] as DateTime))
            if (coupons.firstWhere((c) => c['id'] == p['couponId']) case final c)
              {
                'id': p['id'],
                'tag': p['tag'],
                'title': p['title'],
                'imageUrl': p['imageUrl'],
                'rule': p['rule'],
                'startsAt': (p['startsAt'] as DateTime).toIso8601String(),
                'endsAt': (p['endsAt'] as DateTime).toIso8601String(),
                'couponCode': c['code'],
                'hasProducts': (c['products'] as List).isNotEmpty,
                'isSaved': _walletOf(userId, c) != null,
              },
      ],
    });
  }

  /// Ids dos cafés da promoção (`null` = promoção não encontrada; vazio = todos).
  List<String>? promotionProductIds(String id) {
    final now = _now;
    final p = promotions
        .where((p) => p['id'] == id && !now.isBefore(p['startsAt'] as DateTime) && now.isBefore(p['endsAt'] as DateTime))
        .firstOrNull;
    if (p == null) return null;
    return (coupons.firstWhere((c) => c['id'] == p['couponId'])['products'] as List).cast<String>();
  }

  Json _walletJson(String userId, Json c) {
    final w = _walletOf(userId, c)!;
    return {
      'code': c['code'],
      'rule': c['rule'],
      'expiresAt': _expiresAt(userId, c).toIso8601String(),
      'status': w['status'],
      'origin': w['origin'],
      'expiresToday': _expiresAt(userId, c).difference(_now) < const Duration(hours: 24), // 1.5.0 (022-B)
    };
  }

  ApiResponse wallet(String userId) {
    final now = _now;
    final items = [
      for (final c in coupons)
        if (_walletOf(userId, c) case final w?)
          if (w['status'] != 'used' && (w['uses'] as int) < 1 && _expiresAt(userId, c).isAfter(now) &&
              !now.isBefore(c['startsAt'] as DateTime))
            c,
    ]..sort((a, b) {
        final byDate = _expiresAt(userId, a).compareTo(_expiresAt(userId, b));
        return byDate != 0 ? byDate : (a['code'] as String).compareTo(b['code'] as String);
      });
    // 1.5.0 (022-B): usados e vencidos nos últimos 90 dias, mais recente primeiro.
    final since = now.subtract(const Duration(days: 90));
    final history = <({String code, String rule, String status, DateTime at, String? orderId})>[
      for (final c in coupons)
        if (_walletOf(userId, c) case final w?)
          if (w['usedAt'] case final DateTime at when at.isAfter(since))
            (code: c['code'] as String, rule: c['rule'] as String, status: 'used', at: at, orderId: w['usedOrderId'] as String?)
          else if (w['status'] != 'used' && !_expiresAt(userId, c).isAfter(now) && _expiresAt(userId, c).isAfter(since))
            (code: c['code'] as String, rule: c['rule'] as String, status: 'expired', at: _expiresAt(userId, c), orderId: null),
    ]..sort((a, b) => b.at.compareTo(a.at));
    return ApiResponse(200, {
      'items': [for (final c in items) _walletJson(userId, c)],
      'history': [
        for (final h in history)
          {'code': h.code, 'rule': h.rule, 'status': h.status, 'date': h.at.toIso8601String(), 'orderId': h.orderId},
      ],
    });
  }

  ApiResponse save(String userId, String raw) {
    final code = normalize(Uri.decodeComponent(raw));
    if (code == null) return _validation('code');
    final c = _byCode(userId, code);
    if (c == null) {
      return ApiResponse(404, {
        'error': {'code': 'coupon_not_found', 'message': _message('coupon_not_found', null)},
      });
    }
    if (_now.isAfter(_expiresAt(userId, c))) return _reject('coupon_expired', c);
    _addToWallet(userId, c, 'promotion');
    return ApiResponse(200, _walletJson(userId, c));
  }

  ApiResponse apply(String userId, Json body, String deliveryType) {
    final now = _now;
    final code = normalize(body['code']);
    final c = code == null ? null : _byCode(userId, code);
    if (c == null || _walletOf(userId, c) == null) {
      final locked = _lockedFor(userId);
      if (locked != null) {
        return ApiResponse(429, {
          'error': {
            'code': 'too_many_attempts',
            'message': 'Muitas tentativas. Tente novamente em ${(locked / 60).ceil()} minutos.',
            'details': {'retryAfterSeconds': locked},
          },
        });
      }
    }
    if (code == null || c == null) {
      (_attempts[userId] ??= []).add(now);
      return code == null ? _validation('code') : _reject('coupon_not_found', null);
    }
    final reason = _check(userId, c, _db.cart.rows(userId));
    if (reason != null) return _reject(reason, c);
    _addToWallet(userId, c, 'applied');
    _cartCoupon[userId] = c['id'] as String;
    return ApiResponse(200, _db.cart.cartJson(userId, deliveryType: deliveryType));
  }

  ApiResponse remove(String userId, String deliveryType) {
    _cartCoupon.remove(userId);
    return ApiResponse(200, _db.cart.cartJson(userId, deliveryType: deliveryType));
  }

  void _addToWallet(String userId, Json c, String origin, {DateTime? expiresAt}) {
    (_wallet[userId] ??= {}).putIfAbsent(c['id'] as String, () => {
          'origin': origin,
          'status': 'available',
          'uses': 0,
          'reservedOrderId': null,
          'expiresAt': expiresAt,
        });
  }

  int? _lockedFor(String userId) {
    final now = _now;
    final recent = (_attempts[userId] ?? const <DateTime>[]).where((t) => t.isAfter(now.subtract(attemptWindow))).toList();
    if (recent.length < maxAttempts) return null;
    final left = recent.reduce((a, b) => a.isAfter(b) ? a : b).add(lockTime).difference(now).inSeconds;
    return left > 0 ? left : null;
  }

  static ApiResponse _validation(String field) => ApiResponse(400, {
        'error': {
          'code': 'validation_error',
          'message': 'Dados inválidos.',
          'details': {
            'fields': [MockValidation.field(field, 'format')],
          },
        },
      });

  // ------------------------------------------------------ reserva e consumo

  bool reservedElsewhere(String userId, Json c) {
    final orderId = _walletOf(userId, c)?['reservedOrderId'] as String?;
    if (orderId == null) return false;
    return _db.findOrder(orderId)?['status'] == OrderStatus.awaitingPayment.apiValue;
  }

  void reserve(String userId, Json c, String orderId) {
    final w = _walletOf(userId, c);
    if (w == null) return;
    w['status'] = 'reserved';
    w['reservedOrderId'] = orderId;
  }

  void consume(String orderId) {
    for (final MapEntry(key: userId, value: coupons) in _wallet.entries) {
      for (final MapEntry(key: couponId, value: w) in coupons.entries) {
        if (w['reservedOrderId'] != orderId) continue;
        w['uses'] = (w['uses'] as int) + 1;
        w['status'] = 'used';
        w['reservedOrderId'] = null;
        w['usedOrderId'] = orderId;
        w['usedAt'] = _now; // 022-B: histórico
        if (_cartCoupon[userId] == couponId) _cartCoupon.remove(userId);
      }
    }
  }

  void release(String orderId) {
    for (final coupons in _wallet.values) {
      for (final w in coupons.values) {
        if (w['reservedOrderId'] != orderId) continue;
        w['status'] = 'available';
        w['reservedOrderId'] = null;
      }
    }
  }

  /// 016 A-1: pedido pago e cancelado devolve o cupom à carteira, se ainda estiver no prazo.
  void restore(String orderId) {
    for (final coupons in _wallet.values) {
      for (final w in coupons.values) {
        if (w['usedOrderId'] != orderId) continue;
        w['uses'] = ((w['uses'] as int) - 1).clamp(0, 1 << 30);
        w['usedOrderId'] = null;
        w['usedAt'] = null;
        final expires = w['expiresAt'];
        final expired = expires is DateTime && !expires.isAfter(_now);
        if (!expired) w['status'] = 'available';
      }
    }
  }

  /// Boas-vindas (R8): `BEMVINDO10` na carteira, vencendo em 30 dias.
  void welcome(String userId) => _addToWallet(userId, coupons.firstWhere((c) => c['code'] == 'BEMVINDO10'), 'welcome',
      expiresAt: _now.add(const Duration(days: 30)));
}
