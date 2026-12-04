import '../models/models.dart';
import '../search/search_text.dart';
import 'api_client.dart';
import 'mock_database.dart';
import 'mock_validation.dart';

/// Catálogo da onda 3 no simulador (006 e 031, contrato 1.2.0), **só para testes**: grãos,
/// avaliações, favoritos, indicação do dia, busca e mais pedidos. Mesmas regras do servidor
/// (`server/lib/src/catalog/`), com o mesmo seed.
class MockCatalog {
  MockCatalog(this._db);

  final MockDatabase _db;

  /// Chance do popup da indicação (`RECOMMENDATION_CHANCE` do servidor).
  double recommendationChance = 0.25;

  /// conta → (café → ordem em que foi favoritado). A ordem desempata o mesmo instante.
  late Map<String, Map<String, ({DateTime at, int seq})>> _favorites;
  var _favoriteSeq = 0;
  late List<Json> reviews;

  /// 021-B: favoritos da conta (exportar) e apagar na exclusão.
  List<String> favoriteIdsOf(String userId) => [...?_favorites[userId]?.keys];
  void forgetFavorites(String userId) => _favorites.remove(userId);

  static const beans = <String, Json>{
    'bean_cerrado': {
      'id': 'bean_cerrado',
      'name': 'Arábica Cerrado Mineiro',
      'origin': 'Cerrado Mineiro (MG)',
      'roast': 'medium',
      'illustration': 'bag_classic',
    },
    'bean_sul_minas': {
      'id': 'bean_sul_minas',
      'name': 'Arábica Sul de Minas',
      'origin': 'Sul de Minas (MG)',
      'roast': 'light',
      'illustration': 'bag_light',
    },
    'bean_mogiana': {
      'id': 'bean_mogiana',
      'name': 'Bourbon Amarelo',
      'origin': 'Alta Mogiana (SP)',
      'roast': 'medium',
      'illustration': 'bag_classic',
    },
    'bean_conilon': {
      'id': 'bean_conilon',
      'name': 'Conilon Capixaba',
      'origin': 'Espírito Santo',
      'roast': 'dark',
      'illustration': 'bag_dark',
    },
    'bean_chapada': {
      'id': 'bean_chapada',
      'name': 'Arábica Chapada Diamantina',
      'origin': 'Chapada Diamantina (BA)',
      'roast': 'medium',
      'illustration': 'bag_light',
    },
  };

  /// Clientes de demonstração das avaliações (não entram no app; 006 research R3).
  static const reviewers = {
    'u_r1': 'Carla M.',
    'u_r2': 'João P.',
    'u_r3': 'Marina R.',
    'u_r4': 'Pedro A.',
    'u_r5': 'Luana C.',
  };

  void reset() {
    _favorites = {};
    _favoriteSeq = 0;
    reviews = [
      for (final r in _seedReviews)
        {
          'id': r.$1,
          'productId': r.$2,
          'userId': r.$3,
          'rating': r.$4,
          'comment': r.$5,
          'createdAt': r.$6,
        },
    ];
  }

  // ------------------------------------------------------------- produto

  /// Produto 1.2.0: grão, perfil, ml e a nota calculada das avaliações (006 R2).
  Json productJson(Json stored) {
    final id = stored['id'] as String;
    final mine = reviews.where((r) => r['productId'] == id && _visible(r)).toList();
    final beanId = stored['beanId'] as String?;
    return {
      for (final e in stored.entries)
        if (e.key != 'beanId') e.key: e.value,
      'rating': _average(mine),
      'reviewCount': mine.length,
      'bean': beanId == null ? null : beans[beanId],
    };
  }

  /// Oculta pela moderação (026) não entra na média nem na lista.
  static bool _visible(Json r) => (r['status'] ?? 'visible') == 'visible';

  /// Média com 1 casa, meio para cima; 0 sem avaliações.
  static double _average(List<Json> list) {
    if (list.isEmpty) return 0;
    final sum = list.fold<int>(0, (a, r) => a + (r['rating'] as int));
    return (sum * 10 / list.length).round() / 10;
  }

  // ---------------------------------------------------------- avaliações

  ApiResponse reviewsPage(String productId, Map<String, String> query) {
    final problems = [
      ...MockValidation.pathId(productId),
      ..._intParam(query, 'limit', 1, 20),
      ..._intParam(query, 'offset', 0, 10000),
    ];
    if (problems.isNotEmpty) return _validation(problems);
    if (_db.findProduct(productId) == null) {
      return _error(404, 'product_not_found', 'Produto não encontrado.');
    }
    final limit = int.parse(query['limit'] ?? '5');
    final offset = int.parse(query['offset'] ?? '0');
    final mine = reviews.where((r) => r['productId'] == productId && _visible(r)).toList()
      ..sort((a, b) {
        // 026: a avaliação em destaque vem primeiro.
        final byFeatured = (b['featured'] == true ? 1 : 0) - (a['featured'] == true ? 1 : 0);
        if (byFeatured != 0) return byFeatured;
        final byDate = (b['createdAt'] as String).compareTo(a['createdAt'] as String);
        return byDate != 0 ? byDate : (a['id'] as String).compareTo(b['id'] as String);
      });
    final page = mine.skip(offset).take(limit).toList();
    final next = offset + page.length;
    return ApiResponse(200, {
      'average': _average(mine),
      'total': mine.length,
      'items': [
        for (final r in page)
          {
            'id': r['id'],
            'authorName': r['userId'] == null
                ? 'Cliente' // conta excluída (021-B)
                : reviewers[r['userId']] ?? _shortName(_db.userJson(r['userId'] as String)['name'] as String),
            'rating': r['rating'],
            'comment': r['comment'],
            'createdAt': r['createdAt'],
            // 1.4.0 (019): selo "Comprou este café".
            'verifiedPurchase': r['userId'] != null && _db.ratings.bought(r['userId'] as String, productId),
            'featured': r['featured'] == true, // 1.6.0 (026)
          },
      ],
      'nextOffset': page.isNotEmpty && next < mine.length ? next : null,
    });
  }

  /// "Carla Mendes" → "Carla M." (LGPD: o app nunca recebe o nome completo).
  static String _shortName(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length < 2) return parts.first;
    return '${parts.first} ${parts.last.substring(0, 1).toUpperCase()}.';
  }

  // ----------------------------------------------------------- favoritos

  ApiResponse favorites(String userId) {
    final mine = (_favorites[userId] ?? const {}).entries.toList()
      ..sort((a, b) {
        final byDate = b.value.at.compareTo(a.value.at);
        return byDate != 0 ? byDate : b.value.seq.compareTo(a.value.seq);
      });
    return ApiResponse(200, {
      'items': [
        for (final e in mine)
          if (_db.findProduct(e.key) case final p?) productJson(p),
      ],
    });
  }

  ApiResponse addFavorite(String userId, String productId) {
    final problems = MockValidation.pathId(productId);
    if (problems.isNotEmpty) return _validation(problems);
    if (_db.findProduct(productId) == null) {
      return _error(404, 'product_not_found', 'Produto não encontrado.');
    }
    _favorites
        .putIfAbsent(userId, () => {})
        .putIfAbsent(productId, () => (at: _db.now().toUtc(), seq: ++_favoriteSeq));
    return const ApiResponse(204);
  }

  ApiResponse removeFavorite(String userId, String productId) {
    final problems = MockValidation.pathId(productId);
    if (problems.isNotEmpty) return _validation(problems);
    _favorites[userId]?.remove(productId);
    return const ApiResponse(204);
  }

  // ------------------------------------------------------ indicação do dia

  ApiResponse recommendation(String userId) {
    final pick = MockRecommender.pick(
      products: [
        for (final (i, p) in _db.products.indexed)
          (
            id: p['id'] as String,
            categoryId: p['categoryId'] as String,
            beanId: p['beanId'] as String?,
            available: p['isAvailable'] == true,
            position: i,
          ),
      ],
      recentOrders: _recentProductIds(userId),
      everOrdered: {
        for (final o in _db.allOrders.where((o) => o['userId'] == userId))
          for (final item in (o['items'] as List).cast<Map>()) item['productId'] as String,
      },
      sold: _sold(),
    );
    if (pick == null) return const ApiResponse(204);
    final product = _db.findProduct(pick.productId)!;
    final base = pick.basedOn == null ? null : _db.findProduct(pick.basedOn!);
    return ApiResponse(200, {
      'product': productJson(product),
      'reason': pick.basedOn == null ? 'most_ordered' : 'your_orders',
      'basedOn': base == null ? null : {'productId': base['id'], 'name': base['name']},
      'relation': pick.relation,
      'chance': recommendationChance,
    });
  }

  /// Cafés dos últimos 5 pedidos da conta, do mais recente ao mais antigo, sem repetir.
  List<String> _recentProductIds(String userId) {
    final orders = _db.allOrders.where((o) => o['userId'] == userId).toList()
      ..sort((a, b) {
        final byDate = (b['createdAt'] as String).compareTo(a['createdAt'] as String);
        return byDate != 0 ? byDate : (b['id'] as String).compareTo(a['id'] as String);
      });
    final out = <String>[];
    for (final o in orders.take(5)) {
      for (final item in (o['items'] as List).cast<Map>()) {
        final id = item['productId'] as String;
        if (!out.contains(id)) out.add(id);
      }
    }
    return out;
  }

  /// Quantidade vendida por café na loja (todos os pedidos).
  Map<String, int> _sold() {
    final sold = <String, int>{};
    for (final o in _db.allOrders) {
      for (final item in (o['items'] as List).cast<Map>()) {
        final id = item['productId'] as String;
        sold[id] = (sold[id] ?? 0) + (item['quantity'] as int);
      }
    }
    return sold;
  }

  // -------------------------------------------------------- busca (031)

  ApiResponse search(Map<String, String> query) {
    final problems = <Json>[
      ..._intParam(query, 'limit', 1, 20),
      ..._intParam(query, 'offset', 0, 10000),
    ];
    final categoryId = query['categoryId'];
    if (categoryId != null && !MockValidation.id.hasMatch(categoryId)) {
      problems.add(MockValidation.field('categoryId', 'format'));
    }
    final rawQ = query['q'];
    final cleaned = rawQ == null ? '' : SearchText.clean(rawQ);
    if (rawQ != null && cleaned.isNotEmpty && (cleaned.length < SearchText.minLength || cleaned.length > SearchText.maxLength)) {
      problems.add(MockValidation.field('q', 'length'));
    }
    if (problems.isNotEmpty) return _validation(problems);

    final limit = int.parse(query['limit'] ?? '20');
    final offset = int.parse(query['offset'] ?? '0');
    final term = SearchText.normalize(cleaned);

    final found = <({Json product, int rank, int position})>[];
    for (final (i, p) in _db.products.indexed) {
      if (p['status'] == 'archived') continue; // 025
      if (categoryId != null && p['categoryId'] != categoryId) continue;
      if (term.isEmpty) {
        found.add((product: p, rank: 0, position: i));
        continue;
      }
      final name = SearchText.normalize(p['name'] as String);
      final text = searchText(p);
      if (!text.contains(term)) continue;
      final rank = name.startsWith(term) ? 0 : (name.contains(term) ? 1 : 2);
      found.add((product: p, rank: rank, position: i));
    }
    final ratings = {for (final f in found) f.product['id']: productJson(f.product)['rating'] as double};
    if (term.isEmpty) {
      found.sort((a, b) => a.position.compareTo(b.position));
    } else {
      found.sort((a, b) {
        if (a.rank != b.rank) return a.rank.compareTo(b.rank);
        final byRating = ratings[b.product['id']]!.compareTo(ratings[a.product['id']]!);
        if (byRating != 0) return byRating;
        final byName = (a.product['name'] as String).compareTo(b.product['name'] as String);
        return byName != 0 ? byName : (a.product['id'] as String).compareTo(b.product['id'] as String);
      });
    }
    final page = found.skip(offset).take(limit).toList();
    final next = offset + page.length;
    return ApiResponse(200, {
      'items': [for (final f in page) productJson(f.product)],
      'total': found.length,
      'nextOffset': page.isNotEmpty && next < found.length ? next : null,
    });
  }

  /// Nome, subtítulo, descrição e grão, normalizados (coluna `search_text` do servidor).
  String searchText(Json p) {
    final bean = beans[p['beanId']];
    return SearchText.normalize(
        '${p['name']} ${p['subtitle']} ${p['description']} ${bean == null ? '' : bean['name']}');
  }

  ApiResponse popular() {
    final sold = _sold();
    final list = [
      for (final (i, p) in _db.products.indexed)
        if (p['isAvailable'] == true && (sold[p['id']] ?? 0) > 0) (product: p, sold: sold[p['id']]!, position: i),
    ]..sort((a, b) => a.sold != b.sold ? b.sold.compareTo(a.sold) : a.position.compareTo(b.position));
    return ApiResponse(200, {
      'items': [for (final e in list.take(5)) productJson(e.product)],
    });
  }

  // --------------------------------------------------------------- comum

  static final _digits = RegExp(r'^\d{1,5}$');

  static List<Json> _intParam(Map<String, String> query, String name, int min, int max) {
    final raw = query[name];
    if (raw == null) return const [];
    if (!_digits.hasMatch(raw)) return [MockValidation.field(name, 'type')];
    final value = int.parse(raw);
    return value < min || value > max ? [MockValidation.field(name, 'range')] : const [];
  }

  static ApiResponse _validation(List<Json> fields) =>
      _error(400, 'validation_error', 'Dados inválidos.', {'fields': fields});

  static ApiResponse _error(int status, String code, String message, [Json? details]) => ApiResponse(
        status,
        {
          'error': {'code': code, 'message': message, if (details != null) 'details': details},
        },
      );

  static const _seedReviews = <(String, String, String, int, String?, String)>[
    ('rv_mocha_1', 'p_caffe_mocha', 'u_r1', 5, 'Equilibrado e cremoso, perfeito pro fim de tarde.', '2026-11-12T18:00:00Z'),
    ('rv_mocha_2', 'p_caffe_mocha', 'u_r2', 4, 'Gostei, mas pediria menos doce.', '2026-11-15T10:00:00Z'),
    ('rv_mocha_3', 'p_caffe_mocha', 'u_r3', 5, null, '2026-11-20T21:00:00Z'),
    ('rv_mocha_4', 'p_caffe_mocha', 'u_r5', 5, 'O chocolate não esconde o café.', '2026-11-28T18:00:00Z'),
    ('rv_flat_1', 'p_flat_white', 'u_r1', 4, 'Leite na medida certa.', '2026-11-13T16:30:00Z'),
    ('rv_flat_2', 'p_flat_white', 'u_r2', 4, null, '2026-11-16T09:00:00Z'),
    ('rv_flat_3', 'p_flat_white', 'u_r4', 5, 'Meu preferido para trabalhar.', '2026-11-22T08:15:00Z'),
    ('rv_fusi_1', 'p_mocha_fusi', 'u_r3', 5, 'Gelado é outra coisa.', '2026-11-14T15:00:00Z'),
    ('rv_fusi_2', 'p_mocha_fusi', 'u_r4', 4, 'Forte, do jeito que eu gosto.', '2026-11-19T11:40:00Z'),
    ('rv_fusi_3', 'p_mocha_fusi', 'u_r5', 4, null, '2026-11-25T20:10:00Z'),
    ('rv_panna_1', 'p_caffe_panna', 'u_r1', 3, 'Doce demais para mim.', '2026-11-10T17:00:00Z'),
    ('rv_panna_2', 'p_caffe_panna', 'u_r3', 4, 'Doce e intenso.', '2026-11-17T19:30:00Z'),
    ('rv_panna_3', 'p_caffe_panna', 'u_r5', 5, 'O chantilly é fresco mesmo.', '2026-11-26T16:45:00Z'),
    ('rv_caramel_1', 'p_caramel_machiato', 'u_r1', 5, 'Calda de caramelo no ponto.', '2026-11-11T18:20:00Z'),
    ('rv_caramel_2', 'p_caramel_machiato', 'u_r4', 4, 'Calda boa, sem exagero.', '2026-11-21T10:05:00Z'),
    ('rv_caramel_3', 'p_caramel_machiato', 'u_r3', 5, null, '2026-11-24T22:00:00Z'),
    ('rv_americano_1', 'p_americano', 'u_r2', 4, 'Encorpado e honesto.', '2026-11-18T07:50:00Z'),
    ('rv_americano_2', 'p_americano', 'u_r4', 3, 'Um pouco aguado no G.', '2026-11-23T13:25:00Z'),
    ('rv_americano_3', 'p_americano', 'u_r5', 5, 'Clássico.', '2026-11-27T09:35:00Z'),
  ];
}

/// Indicação do dia (006 research R6), função pura. O servidor tem a mesma regra em
/// `server/lib/src/catalog/recommender.dart`.
abstract final class MockRecommender {
  static ({String productId, String? basedOn, String? relation})? pick({
    required List<({String id, String categoryId, String? beanId, bool available, int position})> products,
    required List<String> recentOrders,
    required Set<String> everOrdered,
    required Map<String, int> sold,
  }) {
    final available = products.where((p) => p.available).toList();
    if (available.isEmpty) return null;
    int best(a, b) {
      final bySold = (sold[b.id] ?? 0).compareTo(sold[a.id] ?? 0);
      return bySold != 0 ? bySold : (a.position as int).compareTo(b.position as int);
    }

    final byId = {for (final p in products) p.id: p};
    for (final onlyNew in [true, false]) {
      for (final baseId in recentOrders) {
        final base = byId[baseId];
        if (base == null) continue;
        for (final relation in const ['category', 'bean']) {
          final candidates = available.where((p) {
            if (p.id == base.id) return false;
            if (onlyNew && everOrdered.contains(p.id)) return false;
            return relation == 'category'
                ? p.categoryId == base.categoryId
                : (base.beanId != null && p.beanId == base.beanId);
          }).toList()
            ..sort(best);
          if (candidates.isNotEmpty) {
            return (productId: candidates.first.id, basedOn: base.id, relation: relation);
          }
        }
      }
    }
    final top = [...available]..sort(best);
    return (productId: top.first.id, basedOn: null, relation: null);
  }
}

/// 021-B: excluir conta apaga os favoritos e deixa as avaliações como "Cliente".
extension MockCatalogForget on MockCatalog {
  void forgetUser(String userId) {
    for (final r in reviews.where((r) => r['userId'] == userId)) {
      r['userId'] = null;
    }
  }
}
