import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/responses.dart';
import '../orders/order_history.dart';
import '../orders/order_routes.dart';
import '../orders/order_status.dart';
import '../validation/validator.dart';

/// Painel de ADM, base (024): índices do dia, pedidos (lista e detalhe só de leitura), registro de
/// ações e a lista de operações da aba Demonstração. O portão de papel fica no `AdminGuard`.
class AdminRoutes {
  AdminRoutes(this.ctx);

  final AppContext ctx;

  static const pageSize = 20;

  /// Fuso de Palmas-TO (`America/Araguaina`, UTC−3 fixo, R4).
  static const palmasOffset = Duration(hours: -3);

  /// `[00:00, 24:00)` do dia de Palmas que contém [now], em UTC.
  static ({DateTime from, DateTime to}) dayOf(DateTime now) {
    final local = now.toUtc().add(palmasOffset);
    final start = DateTime.utc(local.year, local.month, local.day).subtract(palmasOffset);
    return (from: start, to: start.add(const Duration(days: 1)));
  }

  static const orderFilters = {'today', 'open', 'all'};

  /// Status de pedido aceitos no filtro (enum do contrato).
  static const orderStatuses = {
    'placed', 'preparing', 'awaiting_courier', 'on_the_way', 'at_door', 'delivered', 'completed',
    'ready_for_pickup', 'picked_up', 'cancelled', 'awaiting_payment', 'not_paid',
  };

  /// Prefixos do tipo de ação aceitos no filtro do registro.
  static const auditTypes = {
    'demo', 'product', 'promotion', 'coupon', 'fee', 'review', 'user', 'rating', 'courier', 'chat',
  };

  // ------------------------------------------------------------------ índices

  Future<Response> dashboard(Request request) async => jsonOk(await dashboardJson(ctx.query, ctx.now()));

  static Future<Map<String, Object?>> dashboardJson(QueryFn q, DateTime now) async {
    final day = dayOf(now);
    final p = {'from': day.from, 'to': day.to};
    final sales = await q('''
      SELECT COALESCE((SELECT sum(amount * 100) FROM payment_attempts
                        WHERE status = 'approved' AND decided_at >= @from AND decided_at < @to), 0)::int
           - COALESCE((SELECT sum(amount * 100) FROM refunds
                        WHERE kind = 'cancellation' AND status = 'refunded'
                          AND updated_at >= @from AND updated_at < @to), 0)::int''', p);
    final orders = await q('''
      SELECT count(*)::int FROM orders o JOIN payment_attempts pa ON pa.id = o.payment_attempt_id
       WHERE pa.status = 'approved' AND o.created_at >= @from AND o.created_at < @to''', p);
    final open = await q('''
      SELECT count(*)::int FROM orders o JOIN payment_attempts pa ON pa.id = o.payment_attempt_id
       WHERE pa.status = 'approved' AND NOT (o.status = ANY(@closed))''', {'closed': OrderStatusMachine.closed});
    final reviews = await q('SELECT count(*)::int FROM delivery_reviews WHERE decided_at IS NULL');
    return {
      'salesToday': money(sales.first[0] as int),
      'ordersToday': orders.first[0],
      'openOrders': open.first[0],
      'pendingReviews': reviews.first[0],
      'computedAt': utc(now),
    };
  }

  // ------------------------------------------------------------------ pedidos

  Future<Response> orders(Request request) async {
    final q = request.url.queryParameters;
    final problems = <Map<String, String>>[];
    final filter = q['filter'] ?? 'today';
    if (!orderFilters.contains(filter)) problems.add(Validator.field('filter', 'enum'));
    final status = q['status'];
    if (status != null && !orderStatuses.contains(status)) problems.add(Validator.field('status', 'enum'));
    final page = _page(q, problems, const {'filter', 'status'});
    if (problems.isNotEmpty) return validationError(problems);

    final day = dayOf(ctx.now());
    final rows = await ctx.db.query('''
      SELECT o.id, o.status, o.delivery_type, o.payment_method, o.created_at, (o.total * 100)::int AS total,
             u.name AS customer_name,
             (SELECT count(*) FROM order_items i WHERE i.order_id = o.id)::int AS lines,
             (SELECT i.name || ' ' || i.size || ' ×' || i.quantity FROM order_items i
               WHERE i.order_id = o.id ORDER BY i.line LIMIT 1) AS first_item
        FROM orders o LEFT JOIN users u ON u.id = o.user_id
        LEFT JOIN payment_attempts pa ON pa.id = o.payment_attempt_id
       WHERE (@filter <> 'today' OR (o.created_at >= @from AND o.created_at < @to))
         AND (@filter <> 'open' OR (pa.status = 'approved' AND NOT (o.status = ANY(@closed))))
         AND (@status::text IS NULL OR o.status = @status::text)
         AND (@at::timestamptz IS NULL OR (o.created_at, o.id) < (@at::timestamptz, @cid::text))
       ORDER BY o.created_at DESC, o.id DESC
       LIMIT @lim''', {
      'filter': filter,
      'from': day.from,
      'to': day.to,
      'closed': OrderStatusMachine.closed,
      'status': status,
      'at': page.cursor?.at,
      'cid': page.cursor?.id ?? '',
      'lim': page.limit + 1,
    });
    final items = rows.take(page.limit).map((r) => r.toColumnMap()).toList();
    return jsonOk({
      'items': [for (final o in items) _summary(o)],
      'nextCursor': _next(rows.length, page.limit, items),
    });
  }

  static Map<String, Object?> _summary(Map<String, dynamic> o) {
    final lines = o['lines'] as int;
    final first = (o['first_item'] as String?) ?? '';
    final more = lines - 1;
    final id = o['id'] as String;
    return {
      'id': id,
      'number': id.startsWith('ord_') ? id.substring(4) : id,
      'createdAt': utc(o['created_at'] as DateTime),
      'status': o['status'],
      'deliveryType': o['delivery_type'],
      'paymentMethod': o['payment_method'],
      'total': money(o['total'] as int),
      'customerName': (o['customer_name'] as String?) ?? 'Cliente',
      'itemsSummary': more <= 0 ? first : '$first + $more ${more == 1 ? 'item' : 'itens'}',
    };
  }

  /// `GET /admin/orders/{id}`: o pedido como o cliente vê, mais o cliente (nome e @usuário), a
  /// marcação do entregador, a análise e as etapas. Nunca o número do cartão (só os 4 últimos).
  Future<Response> order(Request request, String id) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    final order = await OrderRoutes.orderJson(ctx.query, id, now: ctx.now().toUtc());
    if (order == null) return apiError(404, 'order_not_found', 'Pedido não encontrado.');
    final extra = await ctx.db.query('''
      SELECT u.name, u.username, o.courier_mark, o.courier_marked_at, o.created_at, o.out_for_delivery_at,
             o.at_door_at, o.customer_confirmed_at, o.closed_at, o.cancelled_at,
             r.reason AS review_reason, r.decided_at AS review_decided, r.decision AS review_decision,
             o.courier_id, o.assigned_by, cu.name AS courier_user_name
        FROM orders o LEFT JOIN users u ON u.id = o.user_id
        LEFT JOIN delivery_reviews r ON r.order_id = o.id
        LEFT JOIN users cu ON cu.id = o.courier_id
       WHERE o.id = @id''', {'id': id});
    final e = extra.first.toColumnMap();
    String? at(String k) => e[k] == null ? null : utc(e[k] as DateTime);
    return jsonOk({
      ...order,
      'customer': {'name': (e['name'] as String?) ?? 'Cliente', 'username': e['username']},
      'courierMark': e['courier_mark'],
      // 028: entregador que pegou ou foi designado (nulo = ninguém ainda).
      'assignedCourier': e['courier_id'] == null
          ? null
          : {'id': e['courier_id'], 'name': e['courier_user_name'], 'assignedByAdmin': e['assigned_by'] != null},
      'review': e['review_reason'] == null
          ? null
          : {'reason': e['review_reason'], 'decided': e['review_decided'] != null, 'decision': e['review_decision']},
      'timeline': [
        for (final s in [
          ('placed', at('created_at')),
          ('on_the_way', at('out_for_delivery_at')),
          ('at_door', at('at_door_at')),
          ('courier_marked', at('courier_marked_at')),
          ('customer_confirmed', at('customer_confirmed_at')),
          ('closed', at('closed_at')),
          ('cancelled', at('cancelled_at')),
        ])
          if (s.$2 != null) {'step': s.$1, 'at': s.$2},
      ],
    });
  }

  // ------------------------------------------------------------------ registro

  Future<Response> audit(Request request) async {
    final q = request.url.queryParameters;
    final problems = <Map<String, String>>[];
    DateTime? date(String key) {
      final raw = q[key];
      if (raw == null) return null;
      final d = raw.length > 40 ? null : DateTime.tryParse(raw);
      if (d == null) problems.add(Validator.field(key, 'format'));
      return d?.toUtc();
    }

    final from = date('from');
    final to = date('to');
    final adminId = q['adminId'];
    if (adminId != null && !Validator.id.hasMatch(adminId)) problems.add(Validator.field('adminId', 'format'));
    final type = q['type'];
    if (type != null && !auditTypes.contains(type)) problems.add(Validator.field('type', 'enum'));
    final page = _page(q, problems, const {'from', 'to', 'adminId', 'type'});
    if (problems.isNotEmpty) return validationError(problems);

    final rows = await ctx.db.query('''
      SELECT id, admin_id, admin_username, action, target_type, target_id, before, after, created_at
        FROM audit_log
       WHERE (@from::timestamptz IS NULL OR created_at >= @from::timestamptz)
         AND (@to::timestamptz IS NULL OR created_at < @to::timestamptz)
         AND (@admin::text IS NULL OR admin_id = @admin::text)
         AND (@type::text IS NULL OR split_part(action, '.', 1) = @type::text)
         AND (@at::timestamptz IS NULL OR (created_at, id) < (@at::timestamptz, @cid::text))
       ORDER BY created_at DESC, id DESC
       LIMIT @lim''', {
      'from': from,
      'to': to,
      'admin': adminId,
      'type': type,
      'at': page.cursor?.at,
      'cid': page.cursor?.id ?? '',
      'lim': page.limit + 1,
    });
    final items = rows.take(page.limit).map((r) => r.toColumnMap()).toList();
    return jsonOk({
      'items': [
        for (final a in items)
          {
            'id': a['id'],
            'adminId': a['admin_id'],
            'adminUsername': a['admin_username'],
            'action': a['action'],
            'targetType': a['target_type'],
            'targetId': a['target_id'],
            'before': a['before'],
            'after': a['after'],
            'createdAt': utc(a['created_at'] as DateTime),
          },
      ],
      'nextCursor': _next(rows.length, page.limit, items),
    });
  }

  // ------------------------------------------------------------------ demonstração

  /// Operações da aba Demonstração (FR-013). Com `DEMO_MODE=false`, `enabled: false`.
  Future<Response> demo(Request request) async => jsonOk({
        'enabled': ctx.config.demoMode,
        'operations': ctx.config.demoMode ? demoOperations : const <String>[],
      });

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

  // ------------------------------------------------------------------ apoio

  ({int limit, ({DateTime at, String id})? cursor}) _page(
      Map<String, String> q, List<Map<String, String>> problems, Set<String> allowed) {
    var limit = pageSize;
    if (q['limit'] != null) {
      final l = int.tryParse(q['limit']!);
      if (l == null || l < 1 || l > pageSize) {
        problems.add(Validator.field('limit', 'range'));
      } else {
        limit = l;
      }
    }
    final cursor = q['cursor'] == null ? null : OrderHistoryRoutes.decodeCursor(q['cursor']!);
    if (q['cursor'] != null && cursor == null) problems.add(Validator.field('cursor', 'format'));
    for (final k in q.keys) {
      if (k != 'limit' && k != 'cursor' && !allowed.contains(k)) problems.add(Validator.field(k, 'unknown'));
    }
    return (limit: limit, cursor: cursor);
  }

  static String? _next(int fetched, int limit, List<Map<String, dynamic>> items) =>
      fetched > limit && items.isNotEmpty
          ? OrderHistoryRoutes.encodeCursor(items.last['created_at'] as DateTime, items.last['id'] as String)
          : null;
}

extension on AppContext {
  QueryFn get query => db.query;
}
