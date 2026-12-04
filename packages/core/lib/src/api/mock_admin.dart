import '../models/models.dart';
import 'api_client.dart';
import 'mock_catalog.dart';
import 'mock_database.dart';

/// Painel de ADM, base (024) no simulador, com as mesmas regras do servidor: papel conferido a
/// cada chamada, recusa genérica registrada, registro de ações só de acréscimo, índices do dia no
/// fuso de Palmas e as rotas `/demo/*` só para ADM.
class MockAdmin {
  MockAdmin(this._db);
  final MockDatabase _db;

  /// Registro de ações (mais antigo primeiro; a leitura inverte).
  final audit = <Json>[];

  /// Tentativas negadas (FR-007).
  final denials = <Json>[];

  var _seq = 0;

  void reset() {
    audit.clear();
    denials.clear();
    _seq = 0;
  }

  static const palmasOffset = Duration(hours: -3);
  static const pageSize = 20;
  static const _closed = {'delivered', 'completed', 'picked_up', 'cancelled'};
  static const _statuses = {
    'placed', 'preparing', 'awaiting_courier', 'on_the_way', 'at_door', 'delivered', 'completed',
    'ready_for_pickup', 'picked_up', 'cancelled', 'awaiting_payment', 'not_paid',
  };
  static const _auditTypes = {'demo', 'product', 'promotion', 'coupon', 'fee', 'review', 'user', 'rating', 'courier', 'chat'};
  static const _secret = {'password', 'passwordhash', 'password_hash', 'token', 'number', 'cvv', 'remembertoken'};

  static const demoOperations = [
    'order.advance',
    'order.pix_settle',
    'order.courier',
    'order.review',
    'order.cancellation_settle',
    'order.pix_expiring',
    'deliveries.sweep',
    'legal.publish',
    'reset',
  ];

  String? roleOf(String userId) => _db.users.where((u) => u['id'] == userId).firstOrNull?['role'] as String?;

  bool isAdmin(String userId) => roleOf(userId) == UserRole.adm.apiValue;

  /// Recusa genérica, com a tentativa registrada.
  ApiResponse deny(String userId, String method, String path) {
    denials.add({'userId': userId, 'role': roleOf(userId), 'method': method, 'path': path, 'at': _now()});
    return _error(403, 'forbidden', 'Acesso negado.');
  }

  static Object? redact(Object? value) {
    if (value is Map) {
      return {
        for (final e in value.entries)
          if (!_secret.contains(e.key.toString().toLowerCase())) e.key.toString(): redact(e.value),
      };
    }
    if (value is List) return [for (final v in value) redact(v)];
    return value;
  }

  void record(String adminId, String action, String targetType, {String? targetId, Object? before, Object? after}) {
    final admin = _db.users.where((u) => u['id'] == adminId).firstOrNull;
    if (admin == null) return;
    _seq++;
    audit.add({
      'id': 'aud_${_seq.toString().padLeft(6, '0')}',
      'adminId': adminId,
      'adminUsername': admin['username'],
      'action': action,
      'targetType': targetType,
      'targetId': targetId,
      'before': redact(before),
      'after': redact(after),
      'createdAt': _now(),
    });
  }

  /// `v1/demo/orders/<id>/pix/settle` → `pix_settle` (igual ao servidor).
  static String demoAction(List<String> segments) {
    final rest = segments.skip(1).toList();
    final parts = (rest.length >= 2 && (rest[0] == 'orders' || rest[0] == 'pix'))
        ? [if (rest[0] == 'pix') 'pix', ...rest.skip(2)]
        : rest;
    final name = parts.join('_').replaceAll(RegExp('[^a-z_]'), '');
    return name.isEmpty ? 'operation' : name;
  }

  // ------------------------------------------------------------------ rotas

  ApiResponse dashboard() {
    final day = _day();
    bool today(Json o) => _inDay(o['createdAt'] as String, day);
    final approved = _db.allOrdersRaw.where((o) => (o['payment'] as Json?)?['status'] == 'approved');
    var sales = 0;
    for (final o in approved.where(today)) {
      sales += (((o['summary'] as Json)['total'] as num) * 100).round();
      final refund = (o['cancellation'] as Json?)?['refund'] as Json?;
      if (refund?['status'] == 'refunded') sales -= ((refund!['amount'] as num) * 100).round();
    }
    return ApiResponse(200, {
      'salesToday': sales / 100,
      'ordersToday': approved.where(today).length,
      'openOrders': approved.where((o) => !_closed.contains(o['status'])).length,
      'pendingReviews': _db.delivery.pendingReviews,
      'computedAt': _now(),
    });
  }

  ApiResponse orders(Map<String, String> query) {
    final problems = <Json>[];
    final filter = query['filter'] ?? 'today';
    if (!const {'today', 'open', 'all'}.contains(filter)) problems.add(_field('filter', 'enum'));
    final status = query['status'];
    if (status != null && !_statuses.contains(status)) problems.add(_field('status', 'enum'));
    final page = _page(query, problems, const {'filter', 'status'});
    if (problems.isNotEmpty) return _validation(problems);
    final day = _day();
    final all = _db.allOrdersRaw.where((o) {
      if (filter == 'today' && !_inDay(o['createdAt'] as String, day)) return false;
      if (filter == 'open' &&
          ((o['payment'] as Json?)?['status'] != 'approved' || _closed.contains(o['status']))) {
        return false;
      }
      return status == null || o['status'] == status;
    }).toList()
      ..sort(_newestFirst);
    return _pageOf(all, page, _summary);
  }

  ApiResponse order(String id) {
    if (!RegExp(r'^[a-z0-9_]{1,40}$').hasMatch(id)) return _validation([_field('id', 'format')]);
    final o = _db.findOrder(id);
    if (o == null) return _error(404, 'order_not_found', 'Pedido não encontrado.');
    final user = _db.users.where((u) => u['id'] == o['userId']).firstOrNull;
    return ApiResponse(200, {
      ..._db.ratings.decorate(_db.cart.withPix(o)),
      'customer': {'name': _customerName(o), 'username': user?['username']},
      'assignedCourier': _db.couriers.assignedJson(id), // 028
      ..._db.delivery.adminExtras(o),
    });
  }

  ApiResponse auditPage(Map<String, String> query) {
    final problems = <Json>[];
    DateTime? date(String key) {
      final raw = query[key];
      if (raw == null) return null;
      final d = raw.length > 40 ? null : DateTime.tryParse(raw);
      if (d == null) problems.add(_field(key, 'format'));
      return d?.toUtc();
    }

    final from = date('from');
    final to = date('to');
    final adminId = query['adminId'];
    if (adminId != null && !RegExp(r'^[a-z0-9_]{1,40}$').hasMatch(adminId)) problems.add(_field('adminId', 'format'));
    final type = query['type'];
    if (type != null && !_auditTypes.contains(type)) problems.add(_field('type', 'enum'));
    final page = _page(query, problems, const {'from', 'to', 'adminId', 'type'});
    if (problems.isNotEmpty) return _validation(problems);
    final items = audit.where((a) {
      final at = DateTime.parse(a['createdAt'] as String);
      if (from != null && at.isBefore(from)) return false;
      if (to != null && !at.isBefore(to)) return false;
      if (adminId != null && a['adminId'] != adminId) return false;
      return type == null || (a['action'] as String).split('.').first == type;
    }).toList()
      ..sort(_newestFirst);
    return _pageOf(items, page, (a) => a);
  }

  ApiResponse demo({required bool demoMode}) => ApiResponse(200, {
        'enabled': demoMode,
        'operations': demoMode ? demoOperations : const <String>[],
      });

  // ------------------------------------------------------------------ apoio

  String _now() => _db.now().toUtc().toIso8601String();

  ({DateTime from, DateTime to}) _day() {
    final local = _db.now().toUtc().add(palmasOffset);
    final start = DateTime.utc(local.year, local.month, local.day).subtract(palmasOffset);
    return (from: start, to: start.add(const Duration(days: 1)));
  }

  static bool _inDay(String at, ({DateTime from, DateTime to}) day) {
    final d = DateTime.parse(at).toUtc();
    return !d.isBefore(day.from) && d.isBefore(day.to);
  }

  /// Mais novo primeiro; no empate, o id maior primeiro (como `(created_at, id) DESC`).
  static int _newestFirst(Json a, Json b) {
    final byDate = DateTime.parse(b['createdAt'] as String).compareTo(DateTime.parse(a['createdAt'] as String));
    return byDate != 0 ? byDate : (b['id'] as String).compareTo(a['id'] as String);
  }

  ({int limit, ({DateTime at, String id})? cursor}) _page(Map<String, String> q, List<Json> problems, Set<String> allowed) {
    var limit = pageSize;
    if (q['limit'] != null) {
      final l = int.tryParse(q['limit']!);
      if (l == null || l < 1 || l > pageSize) {
        problems.add(_field('limit', 'range'));
      } else {
        limit = l;
      }
    }
    final cursor = q['cursor'] == null ? null : MockDatabase.decodeCursor(q['cursor']!);
    if (q['cursor'] != null && cursor == null) problems.add(_field('cursor', 'format'));
    for (final k in q.keys) {
      if (k != 'limit' && k != 'cursor' && !allowed.contains(k)) problems.add(_field(k, 'unknown'));
    }
    return (limit: limit, cursor: cursor);
  }

  ApiResponse _pageOf(List<Json> sorted, ({int limit, ({DateTime at, String id})? cursor}) page, Json Function(Json) map) {
    final c = page.cursor;
    final after = c == null
        ? sorted
        : sorted.where((o) {
            final at = DateTime.parse(o['createdAt'] as String);
            return at.isBefore(c.at) || (at == c.at && (o['id'] as String).compareTo(c.id) < 0);
          }).toList();
    final items = after.take(page.limit).toList();
    return ApiResponse(200, {
      'items': [for (final o in items) map(o)],
      'nextCursor': after.length > page.limit
          ? MockDatabase.encodeCursor(DateTime.parse(items.last['createdAt'] as String), items.last['id'] as String)
          : null,
    });
  }

  String _customerName(Json o) {
    final user = _db.users.where((u) => u['id'] == o['userId']).firstOrNull;
    return (user?['name'] as String?) ?? MockCatalog.reviewers[o['userId']] ?? 'Cliente';
  }

  Json _summary(Json o) {
    final items = (o['items'] as List).cast<Json>();
    final first = items.isEmpty ? '' : '${items.first['name']} ${items.first['size']} ×${items.first['quantity']}';
    final more = items.length - 1;
    final id = o['id'] as String;
    return {
      'id': id,
      'number': id.startsWith('ord_') ? id.substring(4) : id,
      'createdAt': o['createdAt'],
      'status': o['status'],
      'deliveryType': o['deliveryType'],
      'paymentMethod': o['paymentMethod'],
      'total': (o['summary'] as Json)['total'],
      'customerName': _customerName(o),
      'itemsSummary': more <= 0 ? first : '$first + $more ${more == 1 ? 'item' : 'itens'}',
    };
  }

  static Json _field(String field, String rule) => {'field': field, 'rule': rule};

  static ApiResponse _validation(List<Json> fields) => MockDatabase.validation(fields);

  static ApiResponse _error(int status, String code, String message) => ApiResponse(status, {
        'error': {'code': code, 'message': message},
      });
}
