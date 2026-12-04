import 'dart:math' as math;

import '../models/models.dart';
import 'api_client.dart';
import 'mock_database.dart';

/// Mapa no simulador (008): sempre o plano B (`source: fallback`), com a mesma geometria
/// aproximada do servidor (`SimulatedMapProvider`), determinística e sem rede. A taxa pela
/// distância (A-3) usa a mesma regra do servidor.
class MockMap {
  MockMap(this._db);
  final MockDatabase _db;

  /// Quando cada pedido saiu para entrega (guardado fora do JSON do pedido).
  final outAt = <String, String>{};

  static const store = (lat: -10.1845, lng: -48.3336);

  /// Pontos das contas do seed por CEP e centros de setor (iguais aos do servidor).
  static const byCep = <String, ({double lat, double lng})>{
    '77006002': (lat: -10.1789, lng: -48.3276),
    '77064540': (lat: -10.3345, lng: -48.2926),
    '77015202': (lat: -10.1948, lng: -48.3360),
    '77001002': store,
  };
  static const sectors = <String, ({double lat, double lng})>{
    'plano diretor norte': (lat: -10.1789, lng: -48.3276),
    'plano diretor sul': (lat: -10.1948, lng: -48.3360),
    'centro (taquaralto)': (lat: -10.3345, lng: -48.2926),
    'taquaralto': (lat: -10.3345, lng: -48.2926),
  };

  /// Ponto do endereço salvo da conta (confirmado ou aproximado); `null` sem endereço.
  ({double lat, double lng})? addressPoint(String userId) {
    final a = _db.accounts.addresses[userId];
    if (a == null) return null;
    final point = a['point'];
    if (point is Map) return (lat: (point['lat'] as num).toDouble(), lng: (point['lng'] as num).toDouble());
    return byCep[a['cep']] ?? sectors[(a['district'] as String? ?? '').trim().toLowerCase()];
  }

  static double distance(({double lat, double lng}) a, ({double lat, double lng}) b) {
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(b.lat - a.lat), dLng = rad(b.lng - a.lng);
    final h = math.pow(math.sin(dLat / 2), 2) + math.cos(rad(a.lat)) * math.cos(rad(b.lat)) * math.pow(math.sin(dLng / 2), 2);
    return 2 * 6371000 * math.asin(math.min(1, math.sqrt(h)));
  }

  /// Trajeto aproximado em "L" (distância em linha reta × 1,3; 7 m/s).
  static ({List<({double lat, double lng})> points, int meters, int seconds}) approximate(({double lat, double lng}) to) {
    final corner = (lat: to.lat, lng: store.lng);
    final points = to == store ? [store, to] : [store, corner, to];
    final meters = (distance(store, to) * 1.3).round();
    return (points: points, meters: meters, seconds: (meters / 7).round());
  }

  /// Taxa (centavos) pela distância até o endereço da conta, com os valores das Taxas do ADM (025;
  /// padrão: R$ 5 até 3 km, + R$ 1/km, teto R$ 15). Sem endereço salvo vale a base.
  int feeCents(String? userId) {
    final p = userId == null ? null : addressPoint(userId);
    if (p == null) return _cents('deliveryBase');
    return feeForMeters(approximate(p).meters);
  }

  int _cents(String key) => ((_db.operation.fees[key] ?? 0) * 100).round();

  /// Mesma regra do servidor (`DeliveryFeeRule.chargedCents`).
  int feeForMeters(int meters) {
    final base = _cents('deliveryBase');
    final baseMeters = ((_db.operation.fees['deliveryBaseKm'] ?? 3) * 1000).round();
    if (meters <= baseMeters) return base;
    final fee = base + ((meters - baseMeters) / 1000).ceil() * _cents('deliveryPerKm');
    final max = _cents('deliveryMax');
    return fee > max ? max : fee;
  }

  // ------------------------------------------------------------ 014-B

  /// Área atendida (mesmo polígono do servidor, `palmas_area.dart`).
  static const polygon = <({double lat, double lng})>[
    (lat: -10.080, lng: -48.365),
    (lat: -10.080, lng: -48.250),
    (lat: -10.200, lng: -48.215),
    (lat: -10.350, lng: -48.195),
    (lat: -10.480, lng: -48.245),
    (lat: -10.480, lng: -48.335),
    (lat: -10.300, lng: -48.360),
    (lat: -10.220, lng: -48.372),
    (lat: -10.150, lng: -48.372),
  ];

  static bool inPalmas(({double lat, double lng}) p) {
    var inside = false;
    for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final a = polygon[i], b = polygon[j];
      final crosses = (a.lat > p.lat) != (b.lat > p.lat) && p.lng < (b.lng - a.lng) * (p.lat - a.lat) / (b.lat - a.lat) + a.lng;
      if (crosses) inside = !inside;
    }
    return inside;
  }

  /// Ponto do cliente (`{lat, lng}`); `null` = formato inválido.
  static ({double lat, double lng})? parsePoint(Object? raw) {
    if (raw is! Map || raw['lat'] is! num || raw['lng'] is! num) return null;
    final lat = (raw['lat'] as num).toDouble(), lng = (raw['lng'] as num).toDouble();
    if (!lat.isFinite || !lng.isFinite || lat.abs() > 90 || lng.abs() > 180) return null;
    return (lat: lat, lng: lng);
  }

  /// `POST /me/address/locate` no simulador: sempre o plano B (CEP conhecido ou centro do setor).
  Json locateJson(String cep, String district) {
    final p = byCep[cep] ?? sectors[district.trim().toLowerCase()];
    return {'point': point(p ?? store), 'found': false, 'source': 'fallback', 'tileUrl': null, 'attribution': null};
  }

  /// `POST /me/address/preview` no simulador (ponto já validado e dentro de Palmas).
  Json previewJson(({double lat, double lng}) p) {
    final route = approximate(p);
    return {
      'destination': point(p),
      'route': {
        'points': [for (final x in route.points) point(x)],
        'distanceMeters': route.meters,
        'durationSeconds': route.seconds,
      },
      'distanceMeters': route.meters,
      'deliveryFee': feeForMeters(route.meters) / 100,
      'source': 'fallback',
    };
  }

  static Json point(({double lat, double lng}) p) => {'lat': p.lat, 'lng': p.lng};

  static String stageLabel(String status, {required bool delivery}) => switch (status) {
        'awaiting_payment' => 'Aguardando pagamento',
        'not_paid' => 'Pagamento não concluído',
        'placed' => 'Pedido confirmado',
        'preparing' => 'Preparação',
        'awaiting_courier' => 'Aguardando entregador',
        'on_the_way' => 'Saiu para entrega',
        'at_door' => 'Estamos na porta',
        'ready_for_pickup' => 'Pronto para retirada',
        'picked_up' => 'Pedido retirado',
        'cancelled' => 'Pedido cancelado',
        'completed' || 'delivered' => delivery ? 'Pedido entregue' : 'Pedido retirado',
        _ => 'Pedido confirmado',
      };

  /// `GET /orders/{id}/map` para um pedido já conferido (dono).
  ApiResponse orderMap(Json order) {
    final status = order['status'] as String;
    final delivery = order['deliveryType'] == 'deliver';
    Json body({Json? destination, Json? route, Json? courier, int? eta}) => {
          'orderId': order['id'],
          'deliveryType': order['deliveryType'],
          'store': point(store),
          'destination': destination,
          'route': route,
          'courier': courier,
          'stage': status,
          'stageLabel': stageLabel(status, delivery: delivery),
          'etaMinutes': eta,
          'source': 'fallback',
          'tileUrl': null,
          'attribution': null,
        };
    if (!delivery) return ApiResponse(200, body());
    final dest = addressPoint(order['userId'] as String) ?? store;
    final route = approximate(dest);
    double fraction;
    if (const {'placed', 'preparing', 'awaiting_courier', 'awaiting_payment', 'not_paid'}.contains(status)) {
      fraction = 0;
    } else if (status == 'on_the_way') {
      final out = DateTime.tryParse(outAt[order['id']] ?? '');
      fraction = out == null || route.seconds == 0
          ? 0
          : (_db.now().toUtc().difference(out).inMilliseconds / (route.seconds * 1000)).clamp(0.0, 0.95);
    } else {
      fraction = 1;
    }
    // 028 R4: o ponto real do GPS com menos de 30 s; senão, a posição pelo trajeto (plano B).
    final gps = const {'on_the_way', 'at_door'}.contains(status) ? _db.couriers.recentPosition(order['id'] as String) : null;
    final position = gps ?? pointAt(route.points, fraction);
    final courier = order['courier'] as Map?;
    return ApiResponse(
        200,
        body(
          destination: point(dest),
          route: {
            'points': [for (final p in route.points) point(p)],
            'distanceMeters': route.meters,
            'durationSeconds': route.seconds,
          },
          courier: courier == null || status == 'cancelled'
              ? null
              : {'name': courier['name'], 'position': point(position), 'source': gps == null ? 'simulated' : 'gps'},
          eta: fraction >= 1 || status == 'cancelled' ? null : ((1 - fraction) * route.seconds / 60).ceil(),
        ));
  }

  static ({double lat, double lng}) pointAt(List<({double lat, double lng})> line, double fraction) {
    if (fraction <= 0) return line.first;
    if (fraction >= 1) return line.last;
    var total = 0.0;
    for (var i = 1; i < line.length; i++) {
      total += distance(line[i - 1], line[i]);
    }
    final target = total * fraction;
    var walked = 0.0;
    for (var i = 1; i < line.length; i++) {
      final step = distance(line[i - 1], line[i]);
      if (walked + step >= target && step > 0) {
        final t = (target - walked) / step;
        final a = line[i - 1], b = line[i];
        return (lat: a.lat + (b.lat - a.lat) * t, lng: a.lng + (b.lng - a.lng) * t);
      }
      walked += step;
    }
    return line.last;
  }
}
