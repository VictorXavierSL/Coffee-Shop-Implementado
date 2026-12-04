import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/responses.dart';
import '../validation/validator.dart';
import '../map/map_routes.dart';
import 'admin_routes.dart';

/// Período do dashboard (027 FR-001), já em UTC: `[from, to)`, com os baldes do gráfico.
class DashboardPeriod {
  DashboardPeriod(this.name, this.from, this.to, this.hourly);
  final String name;
  final DateTime from;
  final DateTime to;

  /// "Hoje" tem um balde por hora; os outros, um por dia de Palmas.
  final bool hourly;

  Duration get step => hourly ? const Duration(hours: 1) : const Duration(days: 1);
  int get buckets => to.difference(from).inMinutes ~/ step.inMinutes;

  int bucketOf(DateTime at) => at.toUtc().difference(from).inMinutes ~/ step.inMinutes;

  Map<String, Object?> toJson() => {
        'period': name,
        'from': utc(from),
        'to': utc(to),
        'granularity': hourly ? 'hour' : 'day',
      };

  static const names = {'today', '7d', '30d', 'custom'};
  static const maxDays = 366;
  static final _date = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Data `AAAA-MM-DD` que existe no calendário (2026-13-40 não passa).
  static DateTime? _day(String? raw) {
    if (raw == null || !_date.hasMatch(raw)) return null;
    final y = int.parse(raw.substring(0, 4)), m = int.parse(raw.substring(5, 7)), d = int.parse(raw.substring(8));
    final date = DateTime.utc(y, m, d);
    return date.year == y && date.month == m && date.day == d ? date : null;
  }

  /// Lê `period`, `from` e `to`. Devolve os problemas (400) ou o período.
  static ({DashboardPeriod? period, List<Map<String, String>> problems}) parse(Map<String, String> q, DateTime now) {
    final problems = <Map<String, String>>[];
    for (final k in q.keys) {
      if (!const {'period', 'from', 'to'}.contains(k)) problems.add(Validator.field(k, 'unknown'));
    }
    final name = q['period'] ?? 'today';
    if (!names.contains(name)) problems.add(Validator.field('period', 'enum'));
    final today = AdminRoutes.dayOf(now);
    DashboardPeriod? period;
    if (name == 'custom') {
      final from = _day(q['from']), to = _day(q['to']);
      if (from == null) problems.add(Validator.field('from', q['from'] == null ? 'required' : 'format'));
      if (to == null) problems.add(Validator.field('to', q['to'] == null ? 'required' : 'format'));
      if (from != null && to != null) {
        final days = to.difference(from).inDays + 1;
        if (days < 1 || days > maxDays) {
          problems.add(Validator.field('to', 'range'));
        } else {
          final start = from.subtract(AdminRoutes.palmasOffset);
          period = DashboardPeriod(name, start, start.add(Duration(days: days)), false);
        }
      }
    } else {
      for (final k in const ['from', 'to']) {
        if (q.containsKey(k)) problems.add(Validator.field(k, 'unknown'));
      }
      if (names.contains(name)) {
        final days = switch (name) { '7d' => 7, '30d' => 30, _ => 1 };
        period = DashboardPeriod(name, today.to.subtract(Duration(days: days)), today.to, name == 'today');
      }
    }
    return (period: problems.isEmpty ? period : null, problems: problems);
  }
}

/// Dashboard do Painel de ADM (027 US1 e US2): resumo, série, rankings e regiões. Todo cálculo é
/// feito aqui (FR-006), em centavos, com as fórmulas da research R1:
/// - pedidos do período = pagamento aprovado e `created_at` no período (fuso de Palmas);
/// - faturamento = valor pago; descontos = desconto da entrega + cupom;
/// - reembolsos = reembolsos de cancelamento concluídos no período (pela data da conclusão);
/// - taxas retidas = taxa de cancelamento + taxa de entrega retidas dos pedidos do período;
/// - custo = custo do momento da compra dos pedidos **não** cancelados antes do preparo;
/// - lucro = faturamento − reembolsos − custo.
class DashboardRoutes {
  DashboardRoutes(this.ctx);

  final AppContext ctx;

  /// Mínimo de avaliações visíveis para entrar em "mais bem avaliados" (FR-003).
  static const minReviews = 3;
  static const top = 10;

  Future<Response> _withPeriod(Request request, Future<Response> Function(DashboardPeriod p) fn) async {
    final parsed = DashboardPeriod.parse(request.url.queryParameters, ctx.now());
    if (parsed.problems.isNotEmpty) return validationError(parsed.problems);
    return fn(parsed.period!);
  }

  /// Pedidos aprovados do período: pago, descontos, custo, cancelado antes do preparo e retidos.
  Future<List<Map<String, dynamic>>> _orders(DashboardPeriod p) async {
    final rows = await ctx.db.query('''
      SELECT o.id, o.user_id, o.delivery_type, o.address_district, o.created_at,
             round(pa.amount * 100)::bigint AS paid,
             round((o.discount + o.coupon_discount) * 100)::bigint AS discounts,
             (o.status = 'cancelled' AND o.cancelled_stage = 'placed') AS before_prep,
             COALESCE((SELECT round(sum(i.unit_cost * i.quantity + i.extras_cost) * 100)
                         FROM order_items i WHERE i.order_id = o.id), 0)::bigint AS cost,
             COALESCE((SELECT round((r.retained_cancellation_fee + r.retained_delivery_fee) * 100)
                         FROM refunds r WHERE r.attempt_id = o.payment_attempt_id AND r.kind = 'cancellation'), 0)::bigint
               AS retained
        FROM orders o JOIN payment_attempts pa ON pa.id = o.payment_attempt_id
       WHERE pa.status = 'approved' AND o.created_at >= @from AND o.created_at < @to''', {'from': p.from, 'to': p.to});
    return [for (final r in rows) r.toColumnMap()];
  }

  /// `GET /admin/dashboard/summary`.
  Future<Response> summary(Request request) => _withPeriod(request, (p) async {
        final orders = await _orders(p);
        final refunds = await ctx.db.query('''
          SELECT updated_at, round(amount * 100)::bigint FROM refunds
           WHERE kind = 'cancellation' AND status = 'refunded' AND updated_at >= @from AND updated_at < @to''',
            {'from': p.from, 'to': p.to});
        final missing = await ctx.db.query('''
          SELECT count(*)::int FROM products p
           WHERE p.status <> 'archived'
             AND EXISTS (SELECT 1 FROM product_sizes s WHERE s.product_id = p.id AND COALESCE(s.cost, 0) = 0)''');

        final seriesRevenue = List<int>.filled(p.buckets, 0);
        final seriesProfit = List<int>.filled(p.buckets, 0);
        void put(DateTime at, int revenue, int profit) {
          final i = p.bucketOf(at);
          if (i < 0 || i >= p.buckets) return;
          seriesRevenue[i] += revenue;
          seriesProfit[i] += profit;
        }

        var revenue = 0, discounts = 0, cost = 0, retained = 0, refunded = 0;
        for (final o in orders) {
          final paid = o['paid'] as int;
          final c = o['before_prep'] == true ? 0 : o['cost'] as int;
          revenue += paid;
          discounts += o['discounts'] as int;
          cost += c;
          retained += o['retained'] as int;
          put(o['created_at'] as DateTime, paid, paid - c);
        }
        for (final r in refunds) {
          final amount = r[1] as int;
          refunded += amount;
          put(r[0] as DateTime, 0, -amount);
        }
        return jsonOk({
          ...p.toJson(),
          'revenue': money(revenue),
          'discounts': money(discounts),
          'refunds': money(refunded),
          'retainedFees': money(retained),
          'cost': money(cost),
          'profit': money(revenue - refunded - cost),
          'orders': orders.length,
          'averageTicket': orders.isEmpty ? 0 : money((revenue / orders.length).round()),
          'missingCostProducts': missing.first[0],
          'series': [
            for (var i = 0; i < p.buckets; i++)
              {'at': utc(p.from.add(p.step * i)), 'revenue': money(seriesRevenue[i]), 'profit': money(seriesProfit[i])},
          ],
          'computedAt': utc(ctx.now()),
        });
      });

  /// `GET /admin/dashboard/rankings`: mais pedidos (unidades, sem os cancelados antes do preparo)
  /// e mais bem avaliados (média das avaliações visíveis, no mínimo 3; de todo o tempo).
  Future<Response> rankings(Request request) => _withPeriod(request, (p) async {
        final most = await ctx.db.query('''
          SELECT i.product_id, COALESCE(max(pr.name), max(i.name)) AS name, sum(i.quantity)::int AS units,
                 round(sum(i.unit_price * i.quantity + i.extras_total) * 100)::bigint AS revenue
            FROM orders o
            JOIN payment_attempts pa ON pa.id = o.payment_attempt_id
            JOIN order_items i ON i.order_id = o.id
            LEFT JOIN products pr ON pr.id = i.product_id
           WHERE pa.status = 'approved' AND o.created_at >= @from AND o.created_at < @to
             AND NOT (o.status = 'cancelled' AND COALESCE(o.cancelled_stage, '') = 'placed')
           GROUP BY i.product_id
           ORDER BY units DESC, revenue DESC, name
           LIMIT @top''', {'from': p.from, 'to': p.to, 'top': top});
        final best = await ctx.db.query('''
          SELECT r.product_id, pr.name, round(avg(r.rating)::numeric, 2)::text AS average, count(*)::int AS total
            FROM product_reviews r JOIN products pr ON pr.id = r.product_id
           WHERE r.status = 'visible'
           GROUP BY r.product_id, pr.name
          HAVING count(*) >= @min
           ORDER BY avg(r.rating) DESC, count(*) DESC, pr.name
           LIMIT @top''', {'min': minReviews, 'top': top});
        return jsonOk({
          ...p.toJson(),
          'mostOrdered': [
            for (final r in most)
              {'productId': r[0], 'name': r[1], 'units': r[2], 'revenue': money(r[3] as int)},
          ],
          'bestRated': [
            for (final r in best)
              {'productId': r[0], 'name': r[1], 'average': double.parse(r[2] as String), 'count': r[3]},
          ],
        });
      });

  /// `GET /admin/dashboard/regions`: bairros por pedidos de entrega (nunca o endereço nem o ponto
  /// de um pedido, FR-004), "Outros" sem bairro e a retirada numa linha à parte.
  Future<Response> regions(Request request) => _withPeriod(request, (p) async {
        final orders = await _orders(p);
        final centers = await ctx.db.query('SELECT district, lat, lng FROM district_centers');
        final centerOf = {for (final c in centers) c[0] as String: {'lat': c[1], 'lng': c[2]}};
        final tiles = ctx.config.mapTileUrl;
        final tileUrl = ctx.config.mapProvider == 'simulated' || tiles.isEmpty ? null : tiles;
        final districts = <String, ({int orders, Set<String> customers, int revenue})>{};
        var pickUp = (orders: 0, customers: <String>{}, revenue: 0);
        for (final o in orders) {
          final customer = (o['user_id'] as String?) ?? 'anon:${o['id']}';
          final paid = o['paid'] as int;
          if (o['delivery_type'] == 'pick_up') {
            pickUp = (orders: pickUp.orders + 1, customers: pickUp.customers..add(customer), revenue: pickUp.revenue + paid);
            continue;
          }
          final raw = (o['address_district'] as String?)?.trim();
          final name = raw == null || raw.isEmpty ? 'Outros' : raw;
          final d = districts[name] ?? (orders: 0, customers: <String>{}, revenue: 0);
          districts[name] = (orders: d.orders + 1, customers: d.customers..add(customer), revenue: d.revenue + paid);
        }
        final list = districts.entries.toList()
          ..sort((a, b) {
            final byOrders = b.value.orders.compareTo(a.value.orders);
            return byOrders != 0 ? byOrders : a.key.compareTo(b.key);
          });
        return jsonOk({
          ...p.toJson(),
          'districts': [
            for (final e in list)
              {
                'name': e.key,
                'orders': e.value.orders,
                'customers': e.value.customers.length,
                'revenue': money(e.value.revenue),
                'center': e.key == 'Outros' ? null : centerOf[e.key.toLowerCase()],
              },
          ],
          'pickUp': {'orders': pickUp.orders, 'customers': pickUp.customers.length, 'revenue': money(pickUp.revenue)},
          // Imagens do mapa (008); sem elas, o app mostra só a lista e o mapa simplificado.
          'tileUrl': tileUrl,
          'attribution': tileUrl == null ? null : MapRoutes.attribution,
        });
      });
}
