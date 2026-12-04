import 'dart:math';

import '../models/models.dart';
import 'api_client.dart';
import 'mock_accounts.dart';
import 'mock_catalog.dart';
import 'mock_database.dart';

/// Operação do Painel de ADM no simulador (025), com as mesmas regras do servidor: cardápio com
/// situação e custos, compatibilidade do cupom por tipo, tamanho e produto, cupom usado travado,
/// taxas com a senha a cada salvamento e a fila de revisões. Toda escrita vai ao registro (024).
class MockAdminOperation {
  MockAdminOperation(this._db);
  final MockDatabase _db;
  final _random = Random();

  static const statuses = {'active', 'unavailable', 'archived'};
  static const sizeCodes = ['S', 'M', 'L'];
  static final _control = RegExp(r'[\x00-\x1F\x7F]');

  /// Taxas (chaves do `settings` do servidor).
  final Map<String, num> fees = {
    'deliveryBase': 5,
    'deliveryBaseKm': 3,
    'deliveryPerKm': 1,
    'deliveryMax': 15,
    'cancellationPercent': 10,
  };
  String? _feesBy;
  DateTime? _feesAt;

  final List<Json> extras = [
    for (final e in const [
      ('extra_shot', 'Dose extra de espresso', 3.0, 2),
      ('extra_whipped', 'Chantilly', 2.5, 1),
      ('extra_caramel', 'Calda de caramelo', 2.0, 2),
      ('extra_chocolate', 'Calda de chocolate', 2.0, 2),
      ('extra_cinnamon', 'Canela', 0.5, 1),
    ])
      {'id': e.$1, 'name': e.$2, 'price': e.$3, 'cost': (e.$3 * 30).round() / 100, 'maxQuantity': e.$4, 'isAvailable': true},
  ];

  final _decisions = <String, Json>{};

  String _id(String prefix) =>
      '${prefix}_${List.generate(10, (_) => 'abcdefghijklmnopqrstuvwxyz0123456789'[_random.nextInt(36)]).join()}';

  static List<Map<String, String>> _text(Object? v, String name, int min, int max, {required bool required}) {
    if (v == null) return required ? [_f(name, 'required')] : const [];
    if (v is! String) return [_f(name, 'format')];
    if (_control.hasMatch(v)) return [_f(name, 'control')];
    final clean = _clean(v);
    if (min > 0 && clean.isEmpty) return [_f(name, 'required')];
    final n = clean.runes.length;
    return n < min || n > max ? [_f(name, 'length')] : const [];
  }

  static String _clean(String v) => v.trim().replaceAll(RegExp(r'\s+'), ' ');
  static Map<String, String> _f(String field, String rule) => {'field': field, 'rule': rule};
  static int? _cents(Object? v, {required int min, int max = 100000000}) {
    if (v is! num) return null;
    final c = (v * 100).round();
    return c < min || c > max || (v * 100 - c).abs() > 1e-6 ? null : c;
  }

  static ApiResponse _error(int status, String code, String message, [Json? details]) =>
      ApiResponse(status, {'error': {'code': code, 'message': message, if (details != null) 'details': details}});

  // ---------------------------------------------------------------- produtos

  bool _sold(String id) => _db.allOrdersRaw.any((o) => (o['items'] as List).any((i) => (i as Json)['productId'] == id));

  Json productJson(Json p) => {
        'id': p['id'],
        'categoryId': p['categoryId'],
        'name': p['name'],
        'subtitle': p['subtitle'],
        'description': p['description'],
        'imageUrl': p['imageUrl'],
        'status': p['status'] ?? (p['isAvailable'] == true ? 'active' : 'unavailable'),
        'sizes': [
          for (final s in (p['sizes'] as List).cast<Json>())
            {
              'code': s['code'],
              'price': s['price'],
              'cost': s['cost'] ?? ((s['price'] as num) * 35).round() / 100,
              'ml': s['ml'],
              'loss': ((s['cost'] ?? 0) as num) > (s['price'] as num),
            },
        ],
        'extras': [...?(p['extras'] as List?)],
        'sold': _sold(p['id'] as String),
        // 025 FR-002: grão, índices de sabor e leite.
        'beanId': p['beanId'],
        'profile': p['profile'] == null ? null : {...(p['profile'] as Map).map((k, v) => MapEntry(k as String, (v as num?)?.toDouble()))},
        'hasMilk': _db.cart.customization.milkProducts.contains(p['id']),
      };

  static const profileKeys = ['bitterness', 'sweetness', 'acidity', 'body'];

  /// `GET /admin/beans`.
  ApiResponse beans() => ApiResponse(200, {
        'items': [...MockCatalog.beans.values]..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String)),
      });

  Json? _product(String id) => _db.products.where((p) => p['id'] == id).firstOrNull;

  ApiResponse products(Map<String, String> query) {
    final status = query['status'];
    if (status != null && !statuses.contains(status)) return MockDatabase.validation([_f('status', 'enum')]);
    return ApiResponse(200, {
      'items': [
        for (final p in _db.products)
          if (status == null || productJson(p)['status'] == status) productJson(p),
      ],
    });
  }

  ApiResponse product(String id) {
    final p = _product(id);
    return p == null ? _productNotFound() : ApiResponse(200, productJson(p));
  }

  List<Map<String, String>> _productProblems(Json b, {required bool create}) => [
        ..._text(b['name'], 'name', 1, 60, required: create),
        ..._text(b['subtitle'], 'subtitle', 0, 80, required: false),
        ..._text(b['description'], 'description', 0, 600, required: false),
        if (b.containsKey('status') && !statuses.contains(b['status'])) _f('status', 'enum'),
        if (create || b.containsKey('categoryId'))
          if (!_db.categories.any((c) => c['id'] == b['categoryId'])) _f('categoryId', 'not_found'),
        if (create || b.containsKey('sizes')) ..._sizes(b['sizes']),
        if (b['beanId'] != null && !MockCatalog.beans.containsKey(b['beanId'])) _f('beanId', 'not_found'),
        if (b['profile'] != null)
          if (b['profile'] is! Map)
            _f('profile', 'format')
          else
            for (final k in profileKeys)
              if ((b['profile'] as Map)[k] is! num || ((b['profile'] as Map)[k] as num) < 0 || ((b['profile'] as Map)[k] as num) > 5 || (((b['profile'] as Map)[k] as num) * 2) % 1 != 0)
                _f('profile.$k', 'range'),
        if (b.containsKey('hasMilk') && b['hasMilk'] is! bool) _f('hasMilk', 'format'),
      ];

  void _writeTaste(Json p, Json b) {
    if (b.containsKey('beanId')) p['beanId'] = b['beanId'];
    if (b.containsKey('profile')) {
      p['profile'] = b['profile'] == null ? null : {for (final k in profileKeys) k: ((b['profile'] as Map)[k] as num).toDouble()};
    }
    if (b['hasMilk'] is bool) {
      final milk = _db.cart.customization.milkProducts;
      b['hasMilk'] == true ? milk.add(p['id'] as String) : milk.remove(p['id']);
    }
  }

  static List<Map<String, String>> _sizes(Object? value) {
    if (value is! List || value.isEmpty || value.length > 3) return [_f('sizes', 'format')];
    final seen = <String>{};
    return [
      for (final (i, s) in value.indexed)
        if (s is! Map || !sizeCodes.contains(s['code']) || !seen.add(s['code'] as String))
          _f('sizes[$i].code', 'enum')
        else if (_cents(s['price'], min: 1) == null)
          _f('sizes[$i].price', 'range')
        else if (_cents(s['cost'], min: 0) == null)
          _f('sizes[$i].cost', 'range'),
    ];
  }

  static List<Json> _sizesFrom(List raw) => [
        for (final s in raw.cast<Map>())
          {
            'code': s['code'],
            'price': _cents(s['price'], min: 1)! / 100,
            'cost': _cents(s['cost'], min: 0)! / 100,
            'ml': s['ml'] ?? const {'S': 150, 'M': 250, 'L': 350}[s['code']],
          },
      ];

  ApiResponse createProduct(String adminId, Json b) {
    final problems = _productProblems(b, create: true);
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    final status = (b['status'] as String?) ?? 'active';
    final p = <String, Object?>{
      'id': _id('p'),
      'categoryId': b['categoryId'],
      'name': _clean(b['name'] as String),
      'subtitle': _clean((b['subtitle'] as String?) ?? ''),
      'description': _clean((b['description'] as String?) ?? ''),
      'imageUrl': null,
      'sizes': _sizesFrom(b['sizes'] as List),
      'features': <String>[],
      'beanId': null,
      'profile': null,
      'status': status,
      'isAvailable': status == 'active',
      'extras': [...?(b['extras'] as List?)],
    };
    _db.products.add(p);
    _writeTaste(p, b);
    final after = productJson(p);
    _db.admin.record(adminId, 'product.create', 'product', targetId: p['id'] as String, after: after);
    return ApiResponse(201, after);
  }

  ApiResponse updateProduct(String adminId, String id, Json b) {
    final p = _product(id);
    if (p == null) return _productNotFound();
    final problems = _productProblems(b, create: false);
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    final before = productJson(p);
    for (final k in const ['name', 'subtitle', 'description']) {
      if (b[k] is String) p[k] = _clean(b[k] as String);
    }
    if (b['categoryId'] is String) p['categoryId'] = b['categoryId'];
    if (b['sizes'] is List) p['sizes'] = _sizesFrom(b['sizes'] as List);
    if (b['extras'] is List) p['extras'] = [...(b['extras'] as List)];
    _writeTaste(p, b);
    if (b['status'] is String) {
      p['status'] = b['status'];
      p['isAvailable'] = b['status'] == 'active';
    }
    final after = productJson(p);
    _db.admin.record(adminId, b['status'] == 'archived' && before['status'] != 'archived' ? 'product.archive' : 'product.update',
        'product',
        targetId: id, before: before, after: after);
    return ApiResponse(200, after);
  }

  ApiResponse deleteProduct(String adminId, String id) {
    final p = _product(id);
    if (p == null) return _productNotFound();
    if (_sold(id)) return _error(409, 'product_sold', 'Este café já foi vendido. Arquive em vez de excluir.');
    final before = productJson(p);
    _db.products.remove(p);
    _db.admin.record(adminId, 'product.delete', 'product', targetId: id, before: before);
    return const ApiResponse(204);
  }

  // ---------------------------------------------------------------- categorias e adicionais

  ApiResponse categories() => ApiResponse(200, {
        'items': [
          for (final (i, c) in _db.categories.indexed)
            {
              'id': c['id'],
              'name': c['name'],
              'position': c['position'] ?? i,
              'products': _db.products.where((p) => p['categoryId'] == c['id']).length,
            },
        ],
      });

  ApiResponse saveCategory(String adminId, Json b, [String? id]) {
    final problems = _text(b['name'], 'name', 1, 30, required: true);
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    final name = _clean(b['name'] as String);
    if (_db.categories.any((c) => (c['name'] as String).toLowerCase() == name.toLowerCase() && c['id'] != id)) {
      return _error(409, 'category_name_taken', 'Já existe uma categoria com esse nome.');
    }
    Json? before;
    late Json c;
    if (id == null) {
      c = {'id': _id('c'), 'name': name, 'position': _db.categories.length};
      _db.categories.add(c);
    } else {
      final i = _db.categories.indexWhere((x) => x['id'] == id);
      if (i < 0) return _error(404, 'not_found', 'Categoria não encontrada.');
      before = {..._db.categories[i]};
      c = {..._db.categories[i], 'name': name, if (b['position'] is int) 'position': b['position']};
      _db.categories[i] = c;
    }
    _db.admin.record(adminId, id == null ? 'category.create' : 'category.update', 'category',
        targetId: c['id'] as String, before: before, after: c);
    return ApiResponse(id == null ? 201 : 200, {...c, 'position': c['position'] ?? 0});
  }

  Json _extraJson(Json e) => {...e, 'loss': (e['cost'] as num) > (e['price'] as num)};

  ApiResponse extrasList() => ApiResponse(200, {
        'items': [for (final e in extras) _extraJson(e)],
      });

  ApiResponse saveExtra(String adminId, Json b, [String? id]) {
    final create = id == null;
    final problems = [
      ..._text(b['name'], 'name', 1, 40, required: create),
      if ((create || b.containsKey('price')) && _cents(b['price'], min: 1) == null) _f('price', 'range'),
      if ((create || b.containsKey('cost')) && _cents(b['cost'], min: 0) == null) _f('cost', 'range'),
      if (b.containsKey('maxQuantity') && (b['maxQuantity'] is! int || (b['maxQuantity'] as int) < 1 || (b['maxQuantity'] as int) > 5))
        _f('maxQuantity', 'range'),
    ];
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    Json? before;
    late Json e;
    if (create) {
      e = {'id': _id('x'), 'name': '', 'price': 0.0, 'cost': 0.0, 'maxQuantity': 3, 'isAvailable': true};
      extras.add(e);
    } else {
      final found = extras.where((x) => x['id'] == id).firstOrNull;
      if (found == null) return _error(404, 'not_found', 'Adicional não encontrado.');
      before = _extraJson({...found});
      e = found;
    }
    if (b['name'] is String) e['name'] = _clean(b['name'] as String);
    if (b.containsKey('price')) e['price'] = _cents(b['price'], min: 1)! / 100;
    if (b.containsKey('cost')) e['cost'] = _cents(b['cost'], min: 0)! / 100;
    if (b['maxQuantity'] is int) e['maxQuantity'] = b['maxQuantity'];
    if (b['isAvailable'] is bool) e['isAvailable'] = b['isAvailable'];
    final after = _extraJson(e);
    _db.admin.record(adminId, create ? 'extra.create' : 'extra.update', 'extra',
        targetId: e['id'] as String, before: before, after: after);
    return ApiResponse(create ? 201 : 200, after);
  }

  // ---------------------------------------------------------------- cupons e promoções

  int _uses(String couponId) => _db.coupons.usesOf(couponId);

  Json couponJson(Json c) {
    final uses = _uses(c['id'] as String);
    return {
      'id': c['id'],
      'code': c['code'],
      'kind': c['kind'],
      'value': c['kind'] == 'percent' ? (c['valueCents'] as int) / 100 : (c['valueCents'] as int) / 100,
      'minProductsTotal': c['minCents'] == null ? null : (c['minCents'] as int) / 100,
      'startsAt': (c['startsAt'] as DateTime).toUtc().toIso8601String(),
      'endsAt': (c['endsAt'] as DateTime).toUtc().toIso8601String(),
      'usesPerAccount': c['usesPerAccount'] ?? 1,
      'isPublic': c['isPublic'],
      'firstOrderOnly': c['firstOrderOnly'],
      'rule': c['rule'],
      'compatibility': {
        'categories': [...?(c['categories'] as List?)],
        'sizes': [...?(c['sizes'] as List?)],
        'products': [...(c['products'] as List)],
      },
      'uses': uses,
      'discountTotal': 0.0,
      'locked': uses > 0,
    };
  }

  ApiResponse coupons() => ApiResponse(200, {
        'items': [for (final c in _db.coupons.coupons) couponJson(c)],
      });

  ApiResponse coupon(String id) {
    final c = _db.coupons.coupons.where((c) => c['id'] == id).firstOrNull;
    return c == null ? _couponNotFound() : ApiResponse(200, couponJson(c));
  }

  static DateTime? _date(Object? v) => v is String ? DateTime.tryParse(v)?.toUtc() : null;

  ApiResponse saveCoupon(String adminId, Json b, [String? id]) {
    final create = id == null;
    final rawCode = b['code'];
    final code = rawCode is String ? rawCode.replaceAll(RegExp(r'\s+'), '').toUpperCase() : null;
    final compat = b['compatibility'];
    List<String>? list(String key) {
      if (compat is! Map || !compat.containsKey(key)) return null;
      final v = compat[key];
      return v is List && v.every((e) => e is String) ? v.cast<String>().toSet().toList() : const ['\u0000'];
    }

    final categories = list('categories'), sizes = list('sizes'), products = list('products');
    final problems = [
      if ((create || b.containsKey('code')) && (code == null || !RegExp(r'^[A-Z0-9]{4,20}$').hasMatch(code)))
        _f('code', 'format'),
      if ((create || b.containsKey('kind')) && !const {'percent', 'fixed'}.contains(b['kind'])) _f('kind', 'enum'),
      if ((create || b.containsKey('value')) &&
          (_cents(b['value'], min: 1) == null || (b['kind'] == 'percent' && (b['value'] as num) > 100)))
        _f('value', 'range'),
      if ((create || b.containsKey('startsAt')) && _date(b['startsAt']) == null) _f('startsAt', 'format'),
      if ((create || b.containsKey('endsAt')) && _date(b['endsAt']) == null) _f('endsAt', 'format'),
      ..._text(b['rule'], 'rule', 1, 200, required: create),
      if (categories != null && categories.any((c) => !_db.categories.any((x) => x['id'] == c)))
        _f('compatibility', 'not_found'),
      if (sizes != null && sizes.any((s) => !sizeCodes.contains(s))) _f('compatibility.sizes', 'enum'),
      if (products != null && products.any((p) => _product(p) == null)) _f('compatibility', 'not_found'),
    ];
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    Json? c = create ? null : _db.coupons.coupons.where((x) => x['id'] == id).firstOrNull;
    if (!create && c == null) return _couponNotFound();
    final before = c == null ? null : couponJson(c);
    final starts = _date(b['startsAt']) ?? c!['startsAt'] as DateTime;
    final ends = _date(b['endsAt']) ?? c!['endsAt'] as DateTime;
    if (!ends.isAfter(starts)) return MockDatabase.validation([_f('endsAt', 'after_start')]);
    if (before != null && before['locked'] == true) {
      final changes = b.keys.where((k) => !const {'endsAt', 'rule'}.contains(k));
      if (changes.isNotEmpty || ends.isAfter(c!['endsAt'] as DateTime)) {
        return _error(409, 'coupon_locked', 'Este cupom já foi usado. Só dá para encurtar a validade ou mudar o texto da regra.');
      }
    }
    if (code != null && _db.coupons.coupons.any((x) => x['code'] == code && x['id'] != id)) {
      return _error(409, 'coupon_code_taken', 'Já existe um cupom com esse código.');
    }
    c ??= {'id': _id('cp'), 'products': <String>[], 'isPublic': true, 'firstOrderOnly': false};
    if (create) _db.coupons.coupons.add(c);
    c
      ..['code'] = code ?? c['code']
      ..['kind'] = b['kind'] ?? c['kind']
      ..['startsAt'] = starts
      ..['endsAt'] = ends;
    if (b.containsKey('value')) c['valueCents'] = _cents(b['value'], min: 1);
    if (b.containsKey('minProductsTotal')) c['minCents'] = b['minProductsTotal'] == null ? null : _cents(b['minProductsTotal'], min: 1);
    if (b['rule'] is String) c['rule'] = _clean(b['rule'] as String);
    if (b['isPublic'] is bool) c['isPublic'] = b['isPublic'];
    if (b['firstOrderOnly'] is bool) c['firstOrderOnly'] = b['firstOrderOnly'];
    if (b['usesPerAccount'] is int) c['usesPerAccount'] = b['usesPerAccount'];
    if (categories != null) c['categories'] = categories;
    if (sizes != null) c['sizes'] = sizes;
    if (products != null) c['products'] = products;
    final after = couponJson(c);
    _db.admin.record(adminId, create ? 'coupon.create' : 'coupon.update', 'coupon',
        targetId: c['id'] as String, before: before, after: after);
    return ApiResponse(create ? 201 : 200, after);
  }

  Json _promotionJson(Json p) => {
        'id': p['id'],
        'tag': p['tag'],
        'title': p['title'],
        'imageUrl': p['imageUrl'],
        'position': p['position'] ?? _db.coupons.promotions.indexOf(p),
        'rule': p['rule'],
        'startsAt': (p['startsAt'] as DateTime?)?.toUtc().toIso8601String(),
        'endsAt': (p['endsAt'] as DateTime?)?.toUtc().toIso8601String(),
        'couponId': p['couponId'],
      };

  ApiResponse promotions() => ApiResponse(200, {
        'items': [for (final p in _db.coupons.promotions) _promotionJson(p)],
      });

  ApiResponse savePromotion(String adminId, Json b, [String? id]) {
    final create = id == null;
    final problems = [
      ..._text(b['title'], 'title', 1, 60, required: create),
      ..._text(b['tag'], 'tag', 1, 20, required: false),
      ..._text(b['rule'], 'rule', 0, 200, required: false),
      if (b['couponId'] != null && !_db.coupons.coupons.any((c) => c['id'] == b['couponId'])) _f('couponId', 'not_found'),
    ];
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    Json? p = create ? null : _db.coupons.promotions.where((x) => x['id'] == id).firstOrNull;
    if (!create && p == null) return _error(404, 'not_found', 'Promoção não encontrada.');
    final before = p == null ? null : _promotionJson(p);
    p ??= {'id': _id('promo'), 'tag': 'Promo', 'imageUrl': null};
    if (create) _db.coupons.promotions.add(p);
    for (final k in const ['title', 'tag', 'rule']) {
      if (b[k] is String) p[k] = _clean(b[k] as String);
    }
    if (b.containsKey('startsAt')) p['startsAt'] = _date(b['startsAt']);
    if (b.containsKey('endsAt')) p['endsAt'] = _date(b['endsAt']);
    if (b.containsKey('couponId')) p['couponId'] = b['couponId'];
    final after = _promotionJson(p);
    _db.admin.record(adminId, create ? 'promotion.create' : 'promotion.update', 'promotion',
        targetId: p['id'] as String, before: before, after: after);
    return ApiResponse(create ? 201 : 200, after);
  }

  // ---------------------------------------------------------------- taxas

  Json _feesJson() => {
        ...fees.map((k, v) => MapEntry(k, v.toDouble())),
        'updatedBy': _feesBy,
        'updatedAt': _feesAt?.toUtc().toIso8601String(),
      };

  ApiResponse getFees() => ApiResponse(200, _feesJson());

  ApiResponse updateFees(String adminId, Json b, String? password) {
    final admin = _db.users.where((u) => u['id'] == adminId).firstOrNull;
    if (password == null || password.isEmpty || admin == null || MockDatabase.testHash(password) != admin['passwordHash']) {
      return _error(403, 'reauth_required', 'Confirme sua senha para concluir esta ação.');
    }
    final base = _cents(b['deliveryBase'], min: 0, max: 10000);
    final perKm = _cents(b['deliveryPerKm'], min: 0, max: 5000);
    final max = _cents(b['deliveryMax'], min: 0, max: 20000);
    final km = b['deliveryBaseKm'];
    final percent = b['cancellationPercent'];
    final problems = [
      if (base == null) _f('deliveryBase', 'range'),
      if (perKm == null) _f('deliveryPerKm', 'range'),
      if (max == null) _f('deliveryMax', 'range'),
      if (km is! num || km < 0 || km > 20) _f('deliveryBaseKm', 'range'),
      if (percent is! num || percent < 0 || percent > 50) _f('cancellationPercent', 'range'),
      if (base != null && max != null && base > max) _f('deliveryMax', 'below_base'),
    ];
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    final before = {...fees};
    fees
      ..['deliveryBase'] = base! / 100
      ..['deliveryBaseKm'] = km as num
      ..['deliveryPerKm'] = perKm! / 100
      ..['deliveryMax'] = max! / 100
      ..['cancellationPercent'] = percent as num;
    _feesBy = admin['username'] as String?;
    _feesAt = _db.now().toUtc();
    _db.admin.record(adminId, 'fees.update', 'settings', targetId: 'fees', before: before, after: {...fees});
    return ApiResponse(200, _feesJson());
  }

  // ---------------------------------------------------------------- revisões

  static const decisions = {
    'divergence': {'confirm_delivery', 'not_delivered'},
    'not_received': {'confirm_delivery', 'not_delivered'},
    'absent': {'wait_retry', 'confirm_delivery', 'cancel_refund', 'refund_all'}, // 028 T016
    'refused': {'keep_cancellation', 'refund_all'},
    'awaiting_confirmation': {'complete_now'},
  };
  static const _priority = {'divergence': 1, 'not_received': 2, 'absent': 2, 'refused': 2, 'awaiting_confirmation': 3};

  ApiResponse reviewQueue() {
    final items = [
      for (final id in _db.delivery.openReviews)
        if (_db.findOrder(id) case final o?)
          {
            'orderId': id,
            'reason': _db.delivery.reasonOf(id),
            'priority': _priority[_db.delivery.reasonOf(id)],
            'enteredAt': _db.delivery.enteredAt(id).toIso8601String(),
            'customerName': _db.users.where((u) => u['id'] == o['userId']).firstOrNull?['name'] ?? 'Cliente',
            'total': (o['summary'] as Json)['total'],
            'status': o['status'],
            'decisions': decisions[_db.delivery.reasonOf(id)]!.toList(),
          },
    ]..sort((a, b) {
        final p = (a['priority'] as int).compareTo(b['priority'] as int);
        return p != 0 ? p : (a['enteredAt'] as String).compareTo(b['enteredAt'] as String);
      });
    return ApiResponse(200, {'items': items});
  }

  Json? _detail(String id) {
    final state = _db.delivery.reviewState(id);
    final o = _db.findOrder(id);
    if (state == null || o == null) return null;
    final reason = _db.delivery.reasonOf(id);
    final d = _decisions[id];
    final user = _db.users.where((u) => u['id'] == o['userId']).firstOrNull;
    return {
      'orderId': id,
      'reason': reason,
      'priority': _priority[reason],
      'enteredAt': _db.delivery.enteredAt(id).toIso8601String(),
      'decidedAt': d?['decidedAt'],
      'decision': d?['decision'],
      'note': d?['note'],
      'decidedBy': d?['decidedBy'],
      'decisions': state ? const <String>[] : decisions[reason]!.toList(),
      'courierMark': _db.delivery.courierMarkOf(id),
      'courierMarkedAt': null,
      'customerConfirmedAt': _db.delivery.customerAtOf(id)?.toIso8601String(),
      'customer': {'name': user?['name'] ?? 'Cliente', 'username': user?['username']},
      'order': o,
    };
  }

  ApiResponse reviewDetail(String id) {
    final d = _detail(id);
    return d == null ? _error(404, 'order_not_found', 'Pedido não encontrado.') : ApiResponse(200, d);
  }

  ApiResponse decide(String adminId, String id, Json b) {
    final decision = b['decision'];
    final problems = [
      if (decision is! String || !decisions.values.any((s) => s.contains(decision))) _f('decision', 'enum'),
      ..._text(b['note'], 'note', 1, 250, required: true),
    ];
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    final state = _db.delivery.reviewState(id);
    final order = _db.findOrder(id);
    if (state == null || order == null) return _error(404, 'order_not_found', 'Pedido não encontrado.');
    final reason = _db.delivery.reasonOf(id);
    if (!decisions[reason]!.contains(decision)) return MockDatabase.validation([_f('decision', 'not_allowed')]);
    if (state) {
      final d = _decisions[id];
      return _error(409, 'review_already_decided', 'Esta revisão já foi decidida${d?['decidedBy'] == null ? '' : ' por @${d!['decidedBy']}'}.',
          {'decidedBy': d?['decidedBy'], 'decidedAt': d?['decidedAt']});
    }
    final status = order['status'];
    _db.delivery.adminDecide(order, decision as String);
    _decisions[id] = {
      'decision': decision,
      'note': _clean(b['note'] as String),
      'decidedBy': _db.users.where((u) => u['id'] == adminId).firstOrNull?['username'],
      'decidedAt': _db.now().toUtc().toIso8601String(),
    };
    _db.admin.record(adminId, 'review.decision', 'order',
        targetId: id, before: {'reason': reason, 'status': status}, after: {'decision': decision, 'status': order['status']});
    return ApiResponse(200, _detail(id)!);
  }

  // ---------------------------------------------------------------- foto do produto

  final _images = <String, ({String type, List<int> bytes, String productId})>{};

  /// `PUT /admin/products/{id}/image`: mesma regra da foto de perfil (tipo pelos bytes, 5 MB).
  ApiResponse uploadImage(String adminId, String id, List<int>? bytes) {
    final p = _product(id);
    if (p == null) return _productNotFound();
    final data = bytes ?? const <int>[];
    if (data.length > 5 * 1024 * 1024) return _error(413, 'payload_too_large', 'A foto passa de 5 MB. Escolha outra.');
    final type = MockAccounts.sniff(data);
    if (type == null) return _error(415, 'unsupported_media_type', 'Envie uma foto JPG ou PNG.');
    _images.removeWhere((_, i) => i.productId == id);
    final imageId = _id('img');
    _images[imageId] = (type: type, bytes: List.of(data), productId: id);
    final before = p['imageUrl'];
    final url = '/v1/product-images/$imageId';
    p['imageUrl'] = url;
    _db.admin.record(adminId, 'product.image', 'product', targetId: id, before: {'imageUrl': before}, after: {'imageUrl': url});
    return ApiResponse(200, {'imageUrl': url});
  }

  /// `GET /product-images/{id}`: público, como a foto de perfil.
  ApiResponse image(String id) {
    final i = _images[id];
    if (i == null) return _error(404, 'not_found', 'Foto não encontrada.');
    return ApiResponse(200, null, {'content-type': i.type, 'x-content-type-options': 'nosniff'}, i.bytes);
  }

  static ApiResponse _productNotFound() => _error(404, 'product_not_found', 'Produto não encontrado.');
  static ApiResponse _couponNotFound() => _error(404, 'coupon_not_found', 'Cupom não encontrado.');
}
