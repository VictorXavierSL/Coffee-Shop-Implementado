import 'dart:math' as math;

import '../models/models.dart';
import 'api_client.dart';
import 'mock_catalog.dart';
import 'mock_database.dart';

/// Painel do entregador (028) no simulador, com as mesmas regras do servidor
/// (`server/lib/src/courier/courier_routes.dart`): pegar atômico com limite de 3, devolver antes de
/// sair, iniciar a viagem, GPS dentro de Palmas e sem pulos, marcações idempotentes pelo `markId`,
/// e a designação pelo ADM. Quem pegou, quando e as posições ficam aqui (fora do JSON do pedido).
class MockCourier {
  MockCourier(this._db);
  final MockDatabase _db;

  static const limit = 3;
  static const active = {'awaiting_courier', 'on_the_way', 'at_door'};
  static const kinds = {'arrived', 'received', 'absent', 'refused', 'retry'};
  static final _uuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
  static const store = (lat: -10.1845, lng: -48.3336);

  final _courierOf = <String, String>{};
  final _pickedAt = <String, DateTime>{};
  final _tripAt = <String, DateTime>{};
  final _assignedBy = <String, String>{};
  final _marks = <String, ({String orderId, String kind})>{};
  final _positions = <String, List<({double lat, double lng, DateTime at})>>{};
  final _lastByCourier = <String, ({double lat, double lng, DateTime at})>{};

  void reset() {
    for (final m in [_courierOf, _pickedAt, _tripAt, _assignedBy, _marks, _positions, _lastByCourier]) {
      m.clear();
    }
  }

  String? courierOf(String orderId) => _courierOf[orderId];
  bool assignedByAdmin(String orderId) => _assignedBy.containsKey(orderId);

  Json? _order(String id) => _db.findOrder(id);
  String _role(String userId) => (_db.users.where((u) => u['id'] == userId).firstOrNull?['role'] as String?) ?? '';

  static ApiResponse _error(int status, String code, String message) =>
      ApiResponse(status, {'error': {'code': code, 'message': message}});
  static ApiResponse _notFound() => _error(404, 'order_not_found', 'Pedido não encontrado.');
  static Json _f(String field, String rule) => {'field': field, 'rule': rule};

  bool _open(Json o) {
    final status = o['status'] as String;
    return active.contains(status) || (status == 'delivered' && _db.delivery.courierMarkOf(o['id'] as String) == null);
  }

  int _activeCount(String courierId, {String? except}) => _courierOf.entries
      .where((e) => e.value == courierId && e.key != except && active.contains(_order(e.key)?['status']))
      .length;

  /// Pedidos do seed de clientes sem endereço usam o endereço da Bia e do Caio (como no servidor).
  static const seedPlaces = {'ord_0961': 'u_bia', 'ord_0962': 'u_caio'};
  static String placeUser(Json o) => seedPlaces[o['id']] ?? o['userId'] as String;

  String _district(Json o) => (_db.accounts.addresses[placeUser(o)]?['district'] as String?) ?? 'Outros';

  Json deliveryJson(Json o) {
    final id = o['id'] as String;
    final open = _open(o);
    final user = _db.users.where((u) => u['id'] == o['userId']).firstOrNull;
    final name = ((user?['name'] as String?) ?? MockCatalog.reviewers[o['userId']])?.trim();
    final dest = _db.map.addressPoint(placeUser(o));
    final mark = _db.delivery.courierMarkOf(id);
    return {
      'orderId': id,
      'number': id.startsWith('ord_') ? id.substring(4) : id,
      'status': o['status'],
      'assignedByAdmin': _assignedBy.containsKey(id),
      'pickedAt': _pickedAt[id]?.toIso8601String(),
      'tripStartedAt': _tripAt[id]?.toIso8601String(),
      'mark': mark,
      'district': _district(o),
      'customerFirstName': open && name != null && name.isNotEmpty ? name.split(RegExp(r'\s+')).first : null,
      'address': open ? ((o['address'] as Json?)?['line'] as String?) : null,
      'destination': open && dest != null ? {'lat': dest.lat, 'lng': dest.lng} : null,
      'items': [
        for (final i in (o['items'] as List).cast<Json>())
          {'name': i['name'], 'size': i['size'], 'quantity': i['quantity'], 'customization': i['customizationSummary']},
      ],
      'canReturn': o['status'] == 'awaiting_courier',
      'retryAvailable': o['status'] == 'at_door' && mark == 'absent',
    };
  }

  static double _distance(double lat1, double lng1, double lat2, double lng2) {
    double rad(double d) => d * math.pi / 180;
    final a = math.pow(math.sin(rad(lat2 - lat1) / 2), 2) +
        math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(rad(lng2 - lng1) / 2), 2);
    return 6371000 * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  // ---------------------------------------------------------------- rotas

  ApiResponse available() {
    final now = _db.now().toUtc();
    final list = _db.allOrdersRaw
        .where((o) => o['status'] == 'awaiting_courier' && o['deliveryType'] == 'deliver' && !_courierOf.containsKey(o['id']))
        .toList()
      ..sort((a, b) => (a['createdAt'] as String).compareTo(b['createdAt'] as String));
    return ApiResponse(200, {
      'items': [
        for (final o in list)
          {
            'orderId': o['id'],
            'district': _district(o),
            'distanceM': switch (_db.map.addressPoint(placeUser(o))) {
              final p? => _distance(store.lat, store.lng, p.lat, p.lng).round(),
              _ => null,
            },
            'itemCount': (o['items'] as List).cast<Json>().fold<int>(0, (a, i) => a + (i['quantity'] as int)),
            'waitingMinutes': now.difference(DateTime.parse(o['createdAt'] as String)).inMinutes.clamp(0, 100000),
          },
      ],
    });
  }

  ApiResponse deliveries(String me) {
    final mine = _db.allOrdersRaw.where((o) => _courierOf[o['id']] == me && _open(o)).toList()
      ..sort((a, b) => (_pickedAt[a['id']] ?? DateTime(0)).compareTo(_pickedAt[b['id']] ?? DateTime(0)));
    return ApiResponse(200, {'items': [for (final o in mine) deliveryJson(o)]});
  }

  ApiResponse history(String me, Map<String, String> query) {
    final problems = [for (final k in query.keys) if (k != 'cursor') _f(k, 'unknown')];
    final cursor = query['cursor'] == null ? null : MockDatabase.decodeCursor(query['cursor']!);
    if (query['cursor'] != null && cursor == null) problems.add(_f('cursor', 'format'));
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    DateTime at(Json o) => _db.delivery.enteredAt(o['id'] as String);
    final done = _db.allOrdersRaw.where((o) => _courierOf[o['id']] == me && !_open(o)).toList()
      ..sort((a, b) {
        final byAt = at(b).compareTo(at(a));
        return byAt != 0 ? byAt : (b['id'] as String).compareTo(a['id'] as String);
      });
    final after = cursor == null
        ? done
        : done.where((o) => at(o).isBefore(cursor.at) || (at(o) == cursor.at && (o['id'] as String).compareTo(cursor.id) < 0)).toList();
    final items = after.take(20).toList();
    String result(Json o) {
      final cancellation = o['cancellation'] as Json?;
      if (o['status'] == 'cancelled') return cancellation?['reason'] == 'refused' ? 'refused' : 'cancelled';
      return _db.delivery.courierMarkOf(o['id'] as String) == 'absent' ? 'absent' : 'received';
    }

    return ApiResponse(200, {
      'items': [
        for (final o in items) {'date': at(o).toIso8601String(), 'district': _district(o), 'result': result(o)},
      ],
      'nextCursor': after.length > 20 ? MockDatabase.encodeCursor(at(items.last), items.last['id'] as String) : null,
    });
  }

  ApiResponse take(String me, String id) {
    final o = _order(id);
    if (o == null) return _notFound();
    if (_activeCount(me) >= limit) {
      return _error(409, 'courier_limit', 'Você já tem $limit entregas. Conclua uma antes de pegar outra.');
    }
    if (_courierOf.containsKey(id) || o['status'] != 'awaiting_courier' || o['deliveryType'] != 'deliver') {
      return _error(409, 'already_taken', 'Outro entregador já pegou este pedido.');
    }
    _set(o, me, assignedBy: null);
    return ApiResponse(200, deliveryJson(o));
  }

  void _set(Json o, String courierId, {required String? assignedBy}) {
    final id = o['id'] as String;
    _courierOf[id] = courierId;
    _pickedAt[id] = _db.now().toUtc();
    if (assignedBy == null) {
      _assignedBy.remove(id);
    } else {
      _assignedBy[id] = assignedBy;
    }
    final name = _db.users.where((u) => u['id'] == courierId).firstOrNull?['name'];
    o['courier'] = {...?(o['courier'] as Json?), 'name': name, 'phone': (o['courier'] as Json?)?['phone'] ?? MockDatabase.courier['phone']};
  }

  ApiResponse giveBack(String me, String id) {
    final o = _order(id);
    if (o == null || _courierOf[id] != me) return _notFound();
    if (o['status'] != 'awaiting_courier') {
      return _error(409, 'trip_started', 'A viagem já começou. Fale com a loja para devolver esta entrega.');
    }
    _courierOf.remove(id);
    _pickedAt.remove(id);
    _assignedBy.remove(id);
    return const ApiResponse(204);
  }

  ApiResponse startTrip(String me) {
    final mine = _db.allOrdersRaw.where((o) => _courierOf[o['id']] == me && o['status'] == 'awaiting_courier').toList();
    if (mine.isEmpty) return _error(409, 'nothing_to_start', 'Pegue uma entrega antes de iniciar a viagem.');
    final now = _db.now().toUtc();
    for (final o in mine) {
      _db.delivery.advance(o); // awaiting_courier → on_the_way, com o aviso ao cliente (020)
      _tripAt[o['id'] as String] = now;
    }
    return ApiResponse(200, {'items': [for (final o in mine) deliveryJson(o)]});
  }

  static DateTime? _at(Object? raw) => raw is String && raw.length <= 40 ? DateTime.tryParse(raw)?.toUtc() : null;

  List<Json> _atProblems(DateTime? at, Object? raw) {
    final now = _db.now().toUtc();
    if (at == null) return [_f('at', 'format')];
    if (at.isAfter(now.add(const Duration(minutes: 1))) || at.isBefore(now.subtract(const Duration(hours: 24)))) {
      return [_f('at', 'range')];
    }
    return const [];
  }

  ApiResponse position(String me, Json body) {
    final lat = body['lat'], lng = body['lng'];
    final at = _at(body['at']);
    final problems = [
      if (lat is! num || lat.isNaN || lat < -90 || lat > 90) _f('lat', 'range'),
      if (lng is! num || lng.isNaN || lng < -180 || lng > 180) _f('lng', 'range'),
      ..._atProblems(at, body['at']),
      for (final k in body.keys)
        if (!const {'lat', 'lng', 'at'}.contains(k)) _f(k, 'unknown'),
    ];
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    const ignored = ApiResponse(202, {'ignored': true});
    final la = (lat as num).toDouble(), ln = (lng as num).toDouble();
    if (la < -10.5 || la > -9.95 || ln < -48.5 || ln > -48.15) return ignored;
    final onStreet = _db.allOrdersRaw
        .where((o) => _courierOf[o['id']] == me && const {'on_the_way', 'at_door'}.contains(o['status']))
        .toList();
    if (onStreet.isEmpty) return ignored;
    final last = _lastByCourier[me];
    if (last != null) {
      final meters = _distance(last.lat, last.lng, la, ln);
      final seconds = at!.difference(last.at).inMilliseconds / 1000;
      if (seconds <= 0 ? meters >= 50 : meters / seconds * 3.6 > 150) return ignored;
    }
    final point = (lat: la, lng: ln, at: at!);
    _lastByCourier[me] = point;
    for (final o in onStreet) {
      (_positions[o['id'] as String] ??= []).add(point);
    }
    return const ApiResponse(204);
  }

  /// Último ponto real com menos de 30 s (para o mapa do cliente, R4).
  ({double lat, double lng})? recentPosition(String orderId) {
    final list = _positions[orderId];
    if (list == null || list.isEmpty) return null;
    final p = list.last;
    return _db.now().toUtc().difference(p.at) <= const Duration(seconds: 30) ? (lat: p.lat, lng: p.lng) : null;
  }

  ApiResponse mark(String me, String id, Json body) {
    final markId = body['markId'], kind = body['kind'];
    final at = _at(body['at']);
    final problems = [
      if (markId is! String || !_uuid.hasMatch(markId)) _f('markId', 'format'),
      if (kind is! String || !kinds.contains(kind)) _f('kind', 'enum'),
      ..._atProblems(at, body['at']),
      for (final k in body.keys)
        if (!const {'markId', 'kind', 'at'}.contains(k)) _f(k, 'unknown'),
    ];
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    final seen = _marks[(markId as String).toLowerCase()];
    final o = _order(id);
    if (seen != null) return seen.orderId == id && o != null ? ApiResponse(200, deliveryJson(o)) : _notFound();
    if (o == null || _courierOf[id] != me) return _notFound();
    final status = o['status'] as String;
    final currentMark = _db.delivery.courierMarkOf(id);
    const invalid = ApiResponse(409, {
      'error': {'code': 'invalid_transition', 'message': 'Esta marcação não vale para a entrega agora. Atualize a tela.'},
    });
    switch (kind) {
      case 'arrived':
        if (status != 'on_the_way') return invalid;
        _db.delivery.advance(o);
      case 'retry':
        if (status != 'at_door' || currentMark != 'absent') return invalid;
        _db.delivery.retry(o);
      default:
        if (kind != 'received' && status != 'at_door' && !(kind == 'absent' && status == 'delivered')) return invalid;
        if (currentMark != null) return invalid;
        final r = _db.delivery.courier(o, kind == 'received' ? 'delivered' : kind);
        if (r.statusCode != 200) return invalid;
    }
    _marks[markId.toLowerCase()] = (orderId: id, kind: kind as String);
    return ApiResponse(200, deliveryJson(o));
  }

  /// Marcações "Cliente ausente" do entregador nos últimos 30 dias (026).
  int absentCount(String courierId) => _marks.values.where((m) => m.kind == 'absent' && _courierOf[m.orderId] == courierId).length;

  Map<String, int> counters(String courierId) => {
        'inProgress': _activeCount(courierId),
        'deliveredToday': _courierOf.entries
            .where((e) => e.value == courierId && const {'delivered', 'completed'}.contains(_order(e.key)?['status']))
            .length,
        'absent30d': absentCount(courierId),
      };

  /// `POST /admin/orders/{id}/courier`.
  ApiResponse assign(String adminId, String id, Json body) {
    final courierId = body['courierId'];
    final problems = [
      if (courierId is! String || !RegExp(r'^[a-z0-9_]{1,40}$').hasMatch(courierId)) _f('courierId', 'format'),
      for (final k in body.keys)
        if (k != 'courierId') _f(k, 'unknown'),
    ];
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    final o = _order(id);
    if (o == null) return _notFound();
    if (o['deliveryType'] != 'deliver' || !const {'placed', 'preparing', 'awaiting_courier', 'on_the_way'}.contains(o['status'])) {
      return _error(409, 'invalid_order_state', 'Só pedidos de entrega em andamento recebem entregador.');
    }
    final courier = _db.users.where((u) => u['id'] == courierId).firstOrNull;
    if (courier == null || _role(courierId as String) != 'entregador' || (courier['status'] ?? 'active') != 'active') {
      return _error(409, 'courier_inactive', 'Escolha um entregador ativo.');
    }
    if (_activeCount(courierId, except: id) >= limit) {
      return _error(409, 'courier_limit', 'Este entregador já tem $limit entregas.');
    }
    final before = _courierOf[id];
    _set(o, courierId, assignedBy: adminId);
    _db.admin.record(adminId, 'courier.assign', 'order', targetId: id, before: {'courierId': before}, after: {'courierId': courierId});
    return _db.admin.order(id);
  }

  /// `assignedCourier` no detalhe do pedido do ADM.
  Json? assignedJson(String orderId) {
    final c = _courierOf[orderId];
    if (c == null) return null;
    return {
      'id': c,
      'name': _db.users.where((u) => u['id'] == c).firstOrNull?['name'],
      'assignedByAdmin': _assignedBy.containsKey(orderId),
    };
  }
}
