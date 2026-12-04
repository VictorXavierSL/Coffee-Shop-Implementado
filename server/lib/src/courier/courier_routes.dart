import 'package:postgres/postgres.dart' show Sql, TxSession;
import 'package:shelf/shelf.dart';

import '../admin/admin_guard.dart';
import '../admin/audit_log.dart';
import '../app_context.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../map/palmas_area.dart';
import '../map/route_math.dart';
import '../notifications/notification_service.dart';
import '../orders/delivery_closing.dart';
import '../orders/delivery_routes.dart';
import '../orders/order_history.dart';
import '../orders/order_routes.dart';
import '../validation/validator.dart';
import 'position_guard.dart';

/// Painel do entregador (028): disponíveis, pegar e devolver, iniciar a viagem, entregas, histórico,
/// posição do GPS e as marcações (idempotentes pelo `markId`). O papel `entregador` é conferido no
/// banco a cada chamada ([requireCourier]); a recusa é a mesma do ADM (`403 forbidden`, registrada).
class CourierRoutes {
  CourierRoutes(this.ctx, this.guard);
  final AppContext ctx;
  final AdminGuard guard;

  /// Limite de entregas ao mesmo tempo por entregador (FR-004).
  static const limit = 3;

  /// Etapas em que a entrega ainda é do entregador.
  static const active = {'awaiting_courier', 'on_the_way', 'at_door'};

  static const kinds = {'arrived', 'received', 'absent', 'refused', 'retry'};
  static final _uuid = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');

  static QueryFn _txq(TxSession tx) => (sql, [params = const {}]) => tx.execute(Sql.named(sql), parameters: params);

  Middleware requireCourier({required bool Function(Request request) applies}) => (inner) => (request) async {
        if (!applies(request)) return inner(request);
        final role = await guard.roleOf(request.userId);
        if (role != 'entregador') return guard.deny(request, request.userId, role);
        return inner(request);
      };

  static Response _notFound() => apiError(404, 'order_not_found', 'Pedido não encontrado.');

  // ------------------------------------------------------------------ leitura

  /// Entrega vista pelo entregador. Dados pessoais (primeiro nome e endereço) só enquanto está em
  /// andamento (FR-010); concluída ou cancelada, só o resultado.
  static Future<Map<String, Object?>?> deliveryJson(QueryFn q, String id) async {
    final r = await q('''
      SELECT o.id, o.status, o.address_line, o.address_district, o.dest_lat, o.dest_lng, o.picked_at,
             o.trip_started_at, o.assigned_by, o.courier_mark, u.name, o.created_at,
             (SELECT r.decided_at IS NULL FROM delivery_reviews r WHERE r.order_id = o.id) AS review_open
        FROM orders o LEFT JOIN users u ON u.id = o.user_id WHERE o.id = @id''', {'id': id});
    if (r.isEmpty) return null;
    final o = r.first.toColumnMap();
    final status = o['status'] as String;
    final open = active.contains(status) || (status == 'delivered' && o['courier_mark'] == null);
    final items = await q('''
      SELECT name, size, quantity, customization_summary FROM order_items WHERE order_id = @id ORDER BY line''', {'id': id});
    final name = (o['name'] as String?)?.trim();
    return {
      'orderId': id,
      'number': id.startsWith('ord_') ? id.substring(4) : id,
      'status': status,
      'assignedByAdmin': o['assigned_by'] != null,
      'pickedAt': o['picked_at'] == null ? null : utc(o['picked_at'] as DateTime),
      'tripStartedAt': o['trip_started_at'] == null ? null : utc(o['trip_started_at'] as DateTime),
      'mark': o['courier_mark'],
      'district': (o['address_district'] as String?) ?? 'Outros',
      'customerFirstName': open && name != null && name.isNotEmpty ? name.split(RegExp(r'\s+')).first : null,
      'address': open ? o['address_line'] : null,
      'destination': open && o['dest_lat'] != null ? {'lat': o['dest_lat'], 'lng': o['dest_lng']} : null,
      'items': [
        for (final i in items) {'name': i[0], 'size': i[1], 'quantity': i[2], 'customization': i[3]},
      ],
      'canReturn': status == 'awaiting_courier',
      'retryAvailable': status == 'at_door' && o['courier_mark'] == 'absent',
    };
  }

  /// `GET /courier/available`: pedidos de entrega esperando entregador, sem dados pessoais.
  Future<Response> available(Request request) async {
    final now = ctx.now().toUtc();
    final r = await ctx.db.query('''
      SELECT o.id, o.address_district, o.distance_m, o.dest_lat, o.dest_lng, o.created_at,
             (SELECT COALESCE(sum(quantity), 0)::int FROM order_items i WHERE i.order_id = o.id)
        FROM orders o
       WHERE o.status = 'awaiting_courier' AND o.delivery_type = 'deliver' AND o.courier_id IS NULL
       ORDER BY o.created_at, o.id''');
    return jsonOk({
      'items': [
        for (final o in r)
          {
            'orderId': o[0],
            'district': (o[1] as String?) ?? 'Outros',
            'distanceM': (o[2] as int?) ??
                (o[3] == null ? null : RouteMath.distance(PalmasArea.store, GeoPoint(o[3] as double, o[4] as double)).round()),
            'itemCount': o[6],
            'waitingMinutes': now.difference(o[5] as DateTime).inMinutes.clamp(0, 100000),
          },
      ],
    });
  }

  /// `GET /courier/deliveries`: as entregas em andamento do entregador.
  Future<Response> deliveries(Request request) async {
    final r = await ctx.db.query('''
      SELECT id FROM orders
       WHERE courier_id = @me
         AND (status IN ('awaiting_courier', 'on_the_way', 'at_door') OR (status = 'delivered' AND courier_mark IS NULL))
       ORDER BY picked_at, id''', {'me': request.userId});
    return jsonOk({
      'items': [for (final row in r) (await deliveryJson(ctx.db.query, row[0] as String))!],
    });
  }

  /// `GET /courier/history?cursor`: concluídas, só data, bairro e resultado.
  Future<Response> history(Request request) async {
    final q = request.url.queryParameters;
    final cursor = q['cursor'] == null ? null : OrderHistoryRoutes.decodeCursor(q['cursor']!);
    final problems = [
      if (q['cursor'] != null && cursor == null) Validator.field('cursor', 'format'),
      for (final k in q.keys)
        if (k != 'cursor') Validator.field(k, 'unknown'),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    final r = await ctx.db.query('''
      SELECT o.id, COALESCE(o.closed_at, o.cancelled_at, o.created_at) AS at, o.address_district, o.status,
             o.courier_mark, o.cancel_reason
        FROM orders o
       WHERE o.courier_id = @me
         AND NOT (o.status IN ('awaiting_courier', 'on_the_way', 'at_door') OR (o.status = 'delivered' AND o.courier_mark IS NULL))
         AND (@at::timestamptz IS NULL OR (COALESCE(o.closed_at, o.cancelled_at, o.created_at), o.id) < (@at::timestamptz, @cid::text))
       ORDER BY at DESC, o.id DESC
       LIMIT 21''', {'me': request.userId, 'at': cursor?.at, 'cid': cursor?.id ?? ''});
    final items = r.take(20).toList();
    String result(List<Object?> o) {
      if (o[3] == 'cancelled') return o[5] == 'refused' ? 'refused' : 'cancelled';
      return o[4] == 'absent' ? 'absent' : 'received';
    }

    return jsonOk({
      'items': [
        for (final o in items) {'date': utc(o[1] as DateTime), 'district': (o[2] as String?) ?? 'Outros', 'result': result(o)},
      ],
      'nextCursor': r.length > 20 ? OrderHistoryRoutes.encodeCursor(items.last[1] as DateTime, items.last[0] as String) : null,
    });
  }

  // ------------------------------------------------------------------ pegar, devolver, iniciar

  /// Conta as entregas em andamento do entregador, com a linha dele travada (pegar em paralelo
  /// não passa do limite).
  static Future<int> _activeCount(QueryFn q, String courierId, {String? except}) async {
    await q('SELECT id FROM users WHERE id = @me FOR UPDATE', {'me': courierId});
    final r = await q('''
      SELECT count(*)::int FROM orders
       WHERE courier_id = @me AND status IN ('awaiting_courier', 'on_the_way', 'at_door')
         AND (@except::text IS NULL OR id <> @except::text)''', {'me': courierId, 'except': except});
    return r.first[0] as int;
  }

  /// `POST /courier/deliveries/{id}/take`: atômico (R2).
  Future<Response> take(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _notFound();
    final me = request.userId;
    final now = ctx.now().toUtc();
    final outcome = await ctx.db.transaction<Object>((tx) async {
      final q = _txq(tx);
      if (await _activeCount(q, me) >= limit) return 'limit';
      final taken = await q('''
        UPDATE orders SET courier_id = @me, picked_at = @now, assigned_by = NULL,
               courier_name = (SELECT name FROM users WHERE id = @me)
         WHERE id = @id AND courier_id IS NULL AND status = 'awaiting_courier' AND delivery_type = 'deliver'
        RETURNING id''', {'id': id, 'me': me, 'now': now});
      if (taken.isEmpty) {
        final exists = await q('SELECT courier_id FROM orders WHERE id = @id', {'id': id});
        return exists.isEmpty ? 'not_found' : 'taken';
      }
      return (await deliveryJson(q, id))!;
    });
    return switch (outcome) {
      'limit' => apiError(409, 'courier_limit', 'Você já tem $limit entregas. Conclua uma antes de pegar outra.'),
      'taken' => apiError(409, 'already_taken', 'Outro entregador já pegou este pedido.'),
      'not_found' => _notFound(),
      final Map<String, Object?> d => jsonOk(d),
      _ => _notFound(),
    };
  }

  /// `POST /courier/deliveries/{id}/return`: só antes de iniciar a viagem.
  Future<Response> giveBack(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _notFound();
    final r = await ctx.db.query('SELECT status FROM orders WHERE id = @id AND courier_id = @me', {'id': id, 'me': request.userId});
    if (r.isEmpty) return _notFound();
    if (r.first[0] != 'awaiting_courier') {
      return apiError(409, 'trip_started', 'A viagem já começou. Fale com a loja para devolver esta entrega.');
    }
    await ctx.db.query('''
      UPDATE orders SET courier_id = NULL, picked_at = NULL, assigned_by = NULL, courier_name = NULL
       WHERE id = @id AND courier_id = @me AND status = 'awaiting_courier' ''', {'id': id, 'me': request.userId});
    return noContent();
  }

  /// `POST /courier/trip/start`: as entregas pegas saem para entrega (016) e o cliente é avisado (020).
  Future<Response> startTrip(Request request) async {
    final me = request.userId;
    final now = ctx.now().toUtc();
    final ids = await ctx.db.transaction<List<String>>((tx) async {
      final q = _txq(tx);
      final r = await q('''
        UPDATE orders SET status = 'on_the_way', out_for_delivery_at = @now, trip_started_at = @now
         WHERE courier_id = @me AND status = 'awaiting_courier'
        RETURNING id''', {'me': me, 'now': now});
      final ids = [for (final row in r) row[0] as String];
      for (final id in ids) {
        await NotificationService.onStatus(q, id, 'awaiting_courier', 'on_the_way', now);
      }
      return ids;
    });
    if (ids.isEmpty) return apiError(409, 'nothing_to_start', 'Pegue uma entrega antes de iniciar a viagem.');
    return jsonOk({
      'items': [for (final id in ids) (await deliveryJson(ctx.db.query, id))!],
    });
  }

  // ------------------------------------------------------------------ posição

  /// `POST /courier/position { lat, lng, at }`: guarda o ponto para as entregas na rua (R3).
  Future<Response> position(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final b = parsed.json!;
    final now = ctx.now().toUtc();
    final lat = b['lat'], lng = b['lng'], rawAt = b['at'];
    final at = rawAt is String && rawAt.length <= 40 ? DateTime.tryParse(rawAt)?.toUtc() : null;
    final problems = [
      if (lat is! num || lat.isNaN || lat < -90 || lat > 90) Validator.field('lat', 'range'),
      if (lng is! num || lng.isNaN || lng < -180 || lng > 180) Validator.field('lng', 'range'),
      if (at == null)
        Validator.field('at', 'format')
      else if (at.isAfter(now.add(const Duration(minutes: 1))) || at.isBefore(now.subtract(const Duration(hours: 24))))
        Validator.field('at', 'range'),
      for (final k in b.keys)
        if (!const {'lat', 'lng', 'at'}.contains(k)) Validator.field(k, 'unknown'),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    final la = (lat as num).toDouble(), ln = (lng as num).toDouble();
    final ignored = Response(202, body: '{"ignored":true}', headers: const {'content-type': 'application/json; charset=utf-8'});
    if (!PositionGuard.inPalmas(la, ln)) return ignored;
    final orders = await ctx.db.query(
        "SELECT id FROM orders WHERE courier_id = @me AND status IN ('on_the_way', 'at_door')", {'me': request.userId});
    if (orders.isEmpty) return ignored;
    final last = await ctx.db.query('''
      SELECT lat, lng, at FROM courier_positions WHERE courier_id = @me ORDER BY at DESC, id DESC LIMIT 1''',
        {'me': request.userId});
    final previous = last.isEmpty
        ? null
        : (lat: last.first[0] as double, lng: last.first[1] as double, at: (last.first[2] as DateTime).toUtc());
    if (!PositionGuard.plausible(previous, la, ln, at!)) return ignored;
    for (final o in orders) {
      await ctx.db.query('''
        INSERT INTO courier_positions (order_id, courier_id, lat, lng, at) VALUES (@order, @me, @lat, @lng, @at)''',
          {'order': o[0], 'me': request.userId, 'lat': la, 'lng': ln, 'at': at});
    }
    return noContent();
  }

  /// Último ponto real do pedido com menos de 30 s (R4); `null` = usar a posição simulada.
  static Future<GeoPoint?> recentPosition(QueryFn q, String orderId, DateTime now) async {
    final r = await q('''
      SELECT lat, lng FROM courier_positions
       WHERE order_id = @id AND at > @since ORDER BY at DESC, id DESC LIMIT 1''',
        {'id': orderId, 'since': now.subtract(const Duration(seconds: 30))});
    return r.isEmpty ? null : GeoPoint(r.first[0] as double, r.first[1] as double);
  }

  // ------------------------------------------------------------------ marcações

  /// `POST /courier/deliveries/{id}/marks { markId, kind, at }` (R5): o mesmo `markId` devolve a
  /// mesma resposta e não marca de novo.
  Future<Response> mark(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _notFound();
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final b = parsed.json!;
    final now = ctx.now().toUtc();
    final markId = b['markId'], kind = b['kind'], rawAt = b['at'];
    final at = rawAt is String && rawAt.length <= 40 ? DateTime.tryParse(rawAt)?.toUtc() : null;
    final problems = [
      if (markId is! String || !_uuid.hasMatch(markId)) Validator.field('markId', 'format'),
      if (kind is! String || !kinds.contains(kind)) Validator.field('kind', 'enum'),
      if (at == null)
        Validator.field('at', 'format')
      else if (at.isAfter(now.add(const Duration(minutes: 1))) || at.isBefore(now.subtract(const Duration(hours: 24))))
        Validator.field('at', 'range'),
      for (final k in b.keys)
        if (!const {'markId', 'kind', 'at'}.contains(k)) Validator.field(k, 'unknown'),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    final me = request.userId;
    final outcome = await ctx.db.transaction<Object>((tx) async {
      final q = _txq(tx);
      final seen = await q('SELECT order_id FROM delivery_marks WHERE mark_id = @m::uuid', {'m': markId});
      if (seen.isNotEmpty) return seen.first[0] == id ? (await deliveryJson(q, id))! : 'not_found';
      final r = await q('''
        SELECT status, at_door_at, customer_confirmed_at, courier_mark, courier_marked_at, courier_id
          FROM orders WHERE id = @id FOR UPDATE''', {'id': id});
      if (r.isEmpty || r.first[5] != me) return 'not_found';
      final s = ClosingState(
        status: r.first[0] as String,
        atDoorAt: r.first[1] as DateTime?,
        customerAt: r.first[2] as DateTime?,
        courierMark: r.first[3] as String?,
        courierAt: r.first[4] as DateTime?,
      );
      switch (kind) {
        case 'arrived':
          if (s.status != 'on_the_way') return 'invalid';
          await q("UPDATE orders SET status = 'at_door', at_door_at = @now WHERE id = @id", {'id': id, 'now': now});
          await NotificationService.onStatus(q, id, 'on_the_way', 'at_door', now);
        case 'retry':
          if (s.status != 'at_door' || s.courierMark != 'absent') return 'invalid';
          await q('''
            UPDATE orders SET status = 'on_the_way', courier_mark = NULL, courier_marked_at = NULL, at_door_at = NULL
             WHERE id = @id''', {'id': id});
          await q('''
            UPDATE delivery_reviews SET decided_at = @now, decision = 'retry'
             WHERE order_id = @id AND reason = 'absent' AND decided_at IS NULL''', {'id': id, 'now': now});
        default:
          final event = switch (kind) {
            'received' => ClosingEvent.courierDelivered,
            'absent' => ClosingEvent.courierAbsent,
            _ => ClosingEvent.courierRefused,
          };
          if (kind != 'received' && s.status != 'at_door' && !(kind == 'absent' && s.status == 'delivered')) {
            return 'invalid'; // ausente e recusado só depois do "Cheguei"
          }
          if (s.courierMark != null) return 'invalid';
          final Closing c;
          try {
            c = DeliveryClosing.next(s, event, now: now, timeout: ctx.config.deliveryConfirmTimeout);
          } on InvalidOrderState {
            return 'invalid';
          }
          await DeliveryRoutes.apply(q, id, s, c, now);
      }
      await q('''
        INSERT INTO delivery_marks (mark_id, order_id, courier_id, kind, marked_at, received_at)
        VALUES (@m::uuid, @id, @me, @kind, @at, @now)''', {'m': markId, 'id': id, 'me': me, 'kind': kind, 'at': at, 'now': now});
      return (await deliveryJson(q, id))!;
    });
    return switch (outcome) {
      'not_found' => _notFound(),
      'invalid' => apiError(409, 'invalid_transition', 'Esta marcação não vale para a entrega agora. Atualize a tela.'),
      final Map<String, Object?> d => jsonOk(d),
      _ => _notFound(),
    };
  }

  // ------------------------------------------------------------------ ADM

  /// `POST /admin/orders/{id}/courier { courierId }` (024 FR-004, nota cruzada): designar ou
  /// redesignar. Só entregador ativo, com o limite de 3; vai ao registro de ações.
  Future<Response> assign(Request request, String id, Future<Response> Function(Request, String) adminOrder) async {
    if (Validator.pathId(id).isNotEmpty) return _notFound();
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final courierId = parsed.json!['courierId'];
    final problems = [
      if (courierId is! String || !Validator.id.hasMatch(courierId)) Validator.field('courierId', 'format'),
      for (final k in parsed.json!.keys)
        if (k != 'courierId') Validator.field(k, 'unknown'),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    final now = ctx.now().toUtc();
    final outcome = await ctx.db.transaction<String>((tx) async {
      final q = _txq(tx);
      final o = await q('SELECT status, delivery_type, courier_id FROM orders WHERE id = @id FOR UPDATE', {'id': id});
      if (o.isEmpty) return 'not_found';
      final status = o.first[0] as String;
      if (o.first[1] != 'deliver' || !const {'placed', 'preparing', 'awaiting_courier', 'on_the_way'}.contains(status)) {
        return 'invalid';
      }
      final c = await q('SELECT role, status FROM users WHERE id = @c', {'c': courierId});
      if (c.isEmpty || c.first[0] != 'entregador' || c.first[1] != 'active') return 'inactive';
      if (await _activeCount(q, courierId as String, except: id) >= limit) return 'limit';
      await q('''
        UPDATE orders SET courier_id = @c, assigned_by = @admin, picked_at = @now,
               courier_name = (SELECT name FROM users WHERE id = @c)
         WHERE id = @id''', {'id': id, 'c': courierId, 'admin': request.userId, 'now': now});
      await AuditLog.record(q,
          adminId: request.userId,
          action: 'courier.assign',
          targetType: 'order',
          targetId: id,
          before: {'courierId': o.first[2]},
          after: {'courierId': courierId},
          now: now);
      return 'ok';
    });
    return switch (outcome) {
      'not_found' => _notFound(),
      'invalid' => apiError(409, 'invalid_order_state', 'Só pedidos de entrega em andamento recebem entregador.'),
      'inactive' => apiError(409, 'courier_inactive', 'Escolha um entregador ativo.'),
      'limit' => apiError(409, 'courier_limit', 'Este entregador já tem $limit entregas.'),
      _ => adminOrder(request, id),
    };
  }
}
