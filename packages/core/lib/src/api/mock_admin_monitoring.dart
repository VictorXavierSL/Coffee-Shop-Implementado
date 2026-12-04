import '../models/models.dart';
import 'api_client.dart';
import 'mock_courier.dart';
import 'mock_database.dart';

/// Painel de ADM, monitoramento (027) no simulador, com as mesmas regras do servidor
/// (`dashboard_routes.dart` e `status_routes.dart`): pedidos aprovados do período no fuso de
/// Palmas, custo do momento da compra, cancelado antes do preparo fora do custo, reembolsos pela
/// data da conclusão, regiões só por bairro e o status com os erros por código.
///
/// O custo, o bairro, a etapa do cancelamento e a data do reembolso ficam aqui (como colunas
/// internas do servidor), fora do JSON do pedido que o cliente vê.
class MockAdminMonitoring {
  MockAdminMonitoring(this._db);
  final MockDatabase _db;

  final _cost = <String, int>{};
  final _district = <String, String?>{};
  final _cancelledStage = <String, String>{};
  final _refundedAt = <String, DateTime>{};
  final _errors = <({String code, DateTime at})>[];
  late DateTime upSince = _db.now().toUtc();

  static const palmasOffset = Duration(hours: -3);
  static const maxDays = 366;
  static const minReviews = 3;
  static const top = 10;

  /// Centros dos bairros conhecidos (os mesmos da migração `022_admin_monitoring.sql`).
  static const centers = <String, ({double lat, double lng})>{
    'plano diretor norte': (lat: -10.1789, lng: -48.3276),
    'plano diretor sul': (lat: -10.1948, lng: -48.3360),
    'centro (taquaralto)': (lat: -10.3345, lng: -48.2926),
    'taquaralto': (lat: -10.3345, lng: -48.2926),
  };

  void reset() {
    _cost.clear();
    _district.clear();
    _cancelledStage.clear();
    _refundedAt.clear();
    _errors.clear();
  }

  // ---------------------------------------------------------------- ganchos

  /// Custo de uma linha agora: custo do tamanho × quantidade + custo dos adicionais × quantidade.
  int lineCost(String productId, String size, int quantity, [List? extras]) {
    final product = _db.products.where((p) => p['id'] == productId).firstOrNull;
    if (product == null) return 0;
    final s = _db.operation.productJson(product)['sizes'] as List;
    final sizeCost = s.cast<Json>().where((x) => x['code'] == size).firstOrNull?['cost'] as num? ?? 0;
    var extrasCents = 0;
    for (final e in (extras ?? const []).cast<Map>()) {
      final extra = _db.operation.extras.where((x) => x['id'] == e['id']).firstOrNull;
      extrasCents += (((extra?['cost'] as num?) ?? 0) * 100).round() * ((e['quantity'] as int?) ?? 1);
    }
    return ((sizeCost * 100).round() + extrasCents) * quantity;
  }

  /// O pedido acabou de ser criado: guarda o custo (o informado pelo carrinho, ou pelos tamanhos)
  /// e o bairro do endereço da conta.
  void onOrderCreated(Json order, {int? costCents}) {
    final id = order['id'] as String;
    _cost[id] = costCents ?? _itemsCost(order);
    _district[id] = order['deliveryType'] == 'deliver'
        ? (_db.accounts.addresses[order['userId']]?['district'] as String?)
        : null;
  }

  void onCancelled(Json order, String stage) => _cancelledStage[order['id'] as String] = stage;

  void onRefunded(Json order) => _refundedAt[order['id'] as String] = _db.now().toUtc();

  /// Toda resposta de erro do simulador: só o código (como `error_events`).
  void onResponse(ApiResponse response) {
    if (response.statusCode < 400) return;
    final body = response.body;
    final error = body?['error'];
    final code = error is Map ? error['code'] : null;
    if (code is String && RegExp(r'^[a-z_]{1,60}$').hasMatch(code)) {
      final now = _db.now().toUtc();
      _errors
        ..add((code: code, at: now))
        ..removeWhere((e) => now.difference(e.at) > const Duration(hours: 24));
    }
  }

  int _itemsCost(Json order) => (order['items'] as List).cast<Json>().fold<int>(
      0, (a, i) => a + lineCost(i['productId'] as String, i['size'] as String, i['quantity'] as int));

  /// Pedidos do seed (sem gancho): custo e bairro de agora, como a migração preenche os antigos.
  int _costOf(Json o) => _cost[o['id']] ??= _itemsCost(o);

  String? _districtOf(Json o) {
    final id = o['id'] as String;
    if (_district.containsKey(id)) return _district[id];
    return o['deliveryType'] == 'deliver'
        ? (_db.accounts.addresses[MockCourier.placeUser(o)]?['district'] as String?)
        : null;
  }

  bool _beforePrep(Json o) => o['status'] == 'cancelled' && _cancelledStage[o['id']] == 'placed';

  // ---------------------------------------------------------------- período

  ({DateTime from, DateTime to, String name, bool hourly})? _period(Map<String, String> q, List<Json> problems) {
    for (final k in q.keys) {
      if (!const {'period', 'from', 'to'}.contains(k)) problems.add(_f(k, 'unknown'));
    }
    final name = q['period'] ?? 'today';
    const names = {'today', '7d', '30d', 'custom'};
    if (!names.contains(name)) problems.add(_f('period', 'enum'));
    final local = _db.now().toUtc().add(palmasOffset);
    final todayStart = DateTime.utc(local.year, local.month, local.day).subtract(palmasOffset);
    final todayEnd = todayStart.add(const Duration(days: 1));
    ({DateTime from, DateTime to, String name, bool hourly})? period;
    if (name == 'custom') {
      final from = _day(q['from']), to = _day(q['to']);
      if (from == null) problems.add(_f('from', q['from'] == null ? 'required' : 'format'));
      if (to == null) problems.add(_f('to', q['to'] == null ? 'required' : 'format'));
      if (from != null && to != null) {
        final days = to.difference(from).inDays + 1;
        if (days < 1 || days > maxDays) {
          problems.add(_f('to', 'range'));
        } else {
          final start = from.subtract(palmasOffset);
          period = (from: start, to: start.add(Duration(days: days)), name: name, hourly: false);
        }
      }
    } else {
      for (final k in const ['from', 'to']) {
        if (q.containsKey(k)) problems.add(_f(k, 'unknown'));
      }
      if (names.contains(name)) {
        final days = switch (name) { '7d' => 7, '30d' => 30, _ => 1 };
        period = (from: todayEnd.subtract(Duration(days: days)), to: todayEnd, name: name, hourly: name == 'today');
      }
    }
    return problems.isEmpty ? period : null;
  }

  static DateTime? _day(String? raw) {
    if (raw == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(raw)) return null;
    final y = int.parse(raw.substring(0, 4)), m = int.parse(raw.substring(5, 7)), d = int.parse(raw.substring(8));
    final date = DateTime.utc(y, m, d);
    return date.year == y && date.month == m && date.day == d ? date : null;
  }

  static Json _periodJson(({DateTime from, DateTime to, String name, bool hourly}) p) => {
        'period': p.name,
        'from': p.from.toIso8601String(),
        'to': p.to.toIso8601String(),
        'granularity': p.hourly ? 'hour' : 'day',
      };

  List<Json> _orders(({DateTime from, DateTime to, String name, bool hourly}) p) => _db.allOrdersRaw.where((o) {
        if ((o['payment'] as Json?)?['status'] != 'approved') return false;
        final at = DateTime.parse(o['createdAt'] as String).toUtc();
        return !at.isBefore(p.from) && at.isBefore(p.to);
      }).toList();

  static int _cents(Object? v) => (((v as num?) ?? 0) * 100).round();

  ApiResponse _with(Map<String, String> query, ApiResponse Function(({DateTime from, DateTime to, String name, bool hourly}) p) fn) {
    final problems = <Json>[];
    final p = _period(query, problems);
    if (problems.isNotEmpty) return MockDatabase.validation(problems);
    return fn(p!);
  }

  // ---------------------------------------------------------------- rotas

  /// `GET /admin/dashboard/summary`.
  ApiResponse summary(Map<String, String> query) => _with(query, (p) {
        final step = p.hourly ? const Duration(hours: 1) : const Duration(days: 1);
        final buckets = p.to.difference(p.from).inMinutes ~/ step.inMinutes;
        final seriesRevenue = List<int>.filled(buckets, 0), seriesProfit = List<int>.filled(buckets, 0);
        void put(DateTime at, int revenue, int profit) {
          final i = at.toUtc().difference(p.from).inMinutes ~/ step.inMinutes;
          if (i < 0 || i >= buckets) return;
          seriesRevenue[i] += revenue;
          seriesProfit[i] += profit;
        }

        final orders = _orders(p);
        var revenue = 0, discounts = 0, cost = 0, retained = 0, refunded = 0;
        for (final o in orders) {
          final paid = _cents((o['summary'] as Json)['total']);
          final c = _beforePrep(o) ? 0 : _costOf(o);
          final summary = o['summary'] as Json;
          revenue += paid;
          discounts += _cents(summary['discount']) + _cents(summary['couponDiscount']);
          cost += c;
          final refund = (o['cancellation'] as Json?)?['refund'] as Json?;
          if (refund != null) retained += _cents(refund['retainedDeliveryFee']) + _cents(refund['retainedCancellationFee']);
          put(DateTime.parse(o['createdAt'] as String), paid, paid - c);
        }
        for (final o in _db.allOrdersRaw) {
          final at = _refundedAt[o['id']];
          final refund = (o['cancellation'] as Json?)?['refund'] as Json?;
          if (at == null || refund?['status'] != 'refunded' || at.isBefore(p.from) || !at.isBefore(p.to)) continue;
          final amount = _cents(refund!['amount']);
          refunded += amount;
          put(at, 0, -amount);
        }
        final missing = _db.products.where((x) {
          final json = _db.operation.productJson(x);
          return json['status'] != 'archived' && (json['sizes'] as List).cast<Json>().any((s) => _cents(s['cost']) == 0);
        }).length;
        return ApiResponse(200, {
          ..._periodJson(p),
          'revenue': revenue / 100,
          'discounts': discounts / 100,
          'refunds': refunded / 100,
          'retainedFees': retained / 100,
          'cost': cost / 100,
          'profit': (revenue - refunded - cost) / 100,
          'orders': orders.length,
          'averageTicket': orders.isEmpty ? 0 : (revenue / orders.length).round() / 100,
          'missingCostProducts': missing,
          'series': [
            for (var i = 0; i < buckets; i++)
              {
                'at': p.from.add(step * i).toIso8601String(),
                'revenue': seriesRevenue[i] / 100,
                'profit': seriesProfit[i] / 100,
              },
          ],
          'computedAt': _db.now().toUtc().toIso8601String(),
        });
      });

  /// `GET /admin/dashboard/rankings`.
  ApiResponse rankings(Map<String, String> query) => _with(query, (p) {
        final units = <String, int>{}, revenue = <String, int>{}, names = <String, String>{};
        for (final o in _orders(p).where((o) => !_beforePrep(o))) {
          for (final i in (o['items'] as List).cast<Json>()) {
            final id = i['productId'] as String;
            final qty = i['quantity'] as int;
            units[id] = (units[id] ?? 0) + qty;
            revenue[id] = (revenue[id] ?? 0) + _cents(i['unitPrice']) * qty;
            names[id] = (_db.products.where((x) => x['id'] == id).firstOrNull?['name'] as String?) ?? i['name'] as String;
          }
        }
        final most = units.keys.toList()
          ..sort((a, b) {
            final byUnits = units[b]!.compareTo(units[a]!);
            if (byUnits != 0) return byUnits;
            final byRevenue = revenue[b]!.compareTo(revenue[a]!);
            return byRevenue != 0 ? byRevenue : names[a]!.compareTo(names[b]!);
          });
        final ratings = <String, List<int>>{};
        for (final r in _db.catalog.reviews.where((r) => (r['status'] ?? 'visible') == 'visible')) {
          (ratings[r['productId'] as String] ??= []).add(r['rating'] as int);
        }
        final best = [
          for (final e in ratings.entries)
            if (e.value.length >= minReviews && _db.products.any((x) => x['id'] == e.key))
              (
                id: e.key,
                name: _db.products.firstWhere((x) => x['id'] == e.key)['name'] as String,
                average: e.value.reduce((a, b) => a + b) / e.value.length,
                count: e.value.length,
              ),
        ]..sort((a, b) {
            final byAverage = b.average.compareTo(a.average);
            if (byAverage != 0) return byAverage;
            final byCount = b.count.compareTo(a.count);
            return byCount != 0 ? byCount : a.name.compareTo(b.name);
          });
        return ApiResponse(200, {
          ..._periodJson(p),
          'mostOrdered': [
            for (final id in most.take(top))
              {'productId': id, 'name': names[id], 'units': units[id], 'revenue': revenue[id]! / 100},
          ],
          'bestRated': [
            for (final b in best.take(top))
              {'productId': b.id, 'name': b.name, 'average': (b.average * 100).round() / 100, 'count': b.count},
          ],
        });
      });

  /// `GET /admin/dashboard/regions`.
  ApiResponse regions(Map<String, String> query) => _with(query, (p) {
        final districts = <String, ({int orders, Set<String> customers, int revenue})>{};
        var pickUp = (orders: 0, customers: <String>{}, revenue: 0);
        for (final o in _orders(p)) {
          final customer = (o['userId'] as String?) ?? 'anon:${o['id']}';
          final paid = _cents((o['summary'] as Json)['total']);
          if (o['deliveryType'] != 'deliver') {
            pickUp = (orders: pickUp.orders + 1, customers: pickUp.customers..add(customer), revenue: pickUp.revenue + paid);
            continue;
          }
          final raw = _districtOf(o)?.trim();
          final name = raw == null || raw.isEmpty ? 'Outros' : raw;
          final d = districts[name] ?? (orders: 0, customers: <String>{}, revenue: 0);
          districts[name] = (orders: d.orders + 1, customers: d.customers..add(customer), revenue: d.revenue + paid);
        }
        final list = districts.entries.toList()
          ..sort((a, b) {
            final byOrders = b.value.orders.compareTo(a.value.orders);
            return byOrders != 0 ? byOrders : a.key.compareTo(b.key);
          });
        return ApiResponse(200, {
          ..._periodJson(p),
          'districts': [
            for (final e in list)
              {
                'name': e.key,
                'orders': e.value.orders,
                'customers': e.value.customers.length,
                'revenue': e.value.revenue / 100,
                'center': switch (centers[e.key.toLowerCase()]) {
                  final c? when e.key != 'Outros' => {'lat': c.lat, 'lng': c.lng},
                  _ => null,
                },
              },
          ],
          'pickUp': {'orders': pickUp.orders, 'customers': pickUp.customers.length, 'revenue': pickUp.revenue / 100},
          'tileUrl': null, // o simulador usa o mapa simplificado
          'attribution': null,
        });
      });

  /// `GET /admin/status`. No simulador tudo está no ar; mapa e CEP aparecem como simulados.
  ApiResponse status(Map<String, String> query, {required String contractVersion}) {
    if (query.isNotEmpty) return MockDatabase.validation([for (final k in query.keys) _f(k, 'unknown')]);
    final now = _db.now().toUtc();
    final at = now.toIso8601String();
    Json service(String id, String label, String state, {bool simulated = true, int? ms}) => {
          'id': id,
          'label': label,
          'state': state,
          'latencyMs': ms,
          'simulated': simulated,
          'checkedAt': at,
          'history24h': {'ok': state == 'ok' ? 1 : 0, 'slow': 0, 'fallback': state == 'fallback' ? 1 : 0, 'down': 0},
        };
    final counts = <String, int>{};
    for (final e in _errors.where((e) => now.difference(e.at) <= const Duration(hours: 24))) {
      counts[e.code] = (counts[e.code] ?? 0) + 1;
    }
    final errors = counts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
    return ApiResponse(200, {
      'services': [
        service('server', 'Servidor', 'ok', simulated: false, ms: 0),
        service('database', 'Banco de dados', 'ok', simulated: false, ms: 0),
        service('map', 'Serviço de mapa', 'fallback'),
        service('cep', 'Serviço de CEP', 'fallback'),
        service('payment', 'Banco de pagamento', 'ok'),
        service('pix', 'Pix', 'ok'),
        service('nfce', 'Emissor da NFC-e', 'ok'),
        service('email', 'Envio de e-mail', 'ok'),
      ],
      'averageResponseMs': 0,
      'ordersPerMinute': 0,
      'upSince': upSince.toIso8601String(),
      'serverVersion': 'simulador',
      'contractVersion': contractVersion,
      'reviewQueue': _db.delivery.pendingReviews,
      'errors24h': [
        for (final e in errors) {'code': e.key, 'count': e.value},
      ],
      'computedAt': at,
    });
  }

  static Json _f(String field, String rule) => {'field': field, 'rule': rule};
}
