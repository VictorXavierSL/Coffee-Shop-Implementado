import 'dart:convert';
import 'dart:math';

import 'package:postgres/postgres.dart';

import '../orders/order_routes.dart' show QueryFn;
import 'map_provider.dart';
import 'palmas_area.dart';
import 'route_math.dart';

/// Trajeto pronto para o contrato, com a origem (`osm`, `cache` ou `fallback`).
class ResolvedRoute {
  const ResolvedRoute(this.route, this.source, [this.routeId]);
  final MapRoute route;
  final String source;
  final String? routeId;
}

/// Regras do mapa no servidor (008 research R2, R4 e R5): destino do cliente, trajeto com cache
/// e plano B, distância usada na taxa e posição do entregador por etapa.
class MapService {
  MapService(this.provider, {required this.cacheDays, required this.now});

  final MapProvider provider;
  final int cacheDays;
  final DateTime Function() now;
  final _random = Random.secure();

  /// 027: avisa o status do servidor de cada consulta ao provedor (`ok`, `slow` ou `fallback`).
  void Function(String state, int? latencyMs)? report;

  Future<T> _timed<T>(Future<T> Function() call) async {
    final watch = Stopwatch()..start();
    try {
      final result = await call();
      final ms = watch.elapsedMilliseconds;
      report?.call(ms > 1000 ? 'slow' : 'ok', ms);
      return result;
    } on MapUnavailable {
      report?.call('fallback', watch.elapsedMilliseconds);
      rethrow;
    }
  }

  static double _round5(double v) => (v * 1e5).roundToDouble() / 1e5;

  /// Ponto do endereço da conta, sem rede: confirmado (014-B), cache de endereço, ou o
  /// aproximado (CEP conhecido / centro do setor). `null` sem endereço salvo.
  static Future<({GeoPoint point, bool confirmed})?> addressPoint(QueryFn q, String userId) async {
    final r = await q('''
      SELECT a.latitude, a.longitude, a.point_status, a.cep, a.street, a.district, a.block, a.lot
        FROM addresses a WHERE a.user_id = @user''', {'user': userId});
    if (r.isEmpty) return null;
    final row = r.first;
    if (row[0] != null && row[1] != null) {
      return (point: GeoPoint(row[0] as double, row[1] as double), confirmed: row[2] == 'confirmed');
    }
    final address = GeoAddress(
        cep: row[3] as String, street: row[4] as String, district: row[5] as String, block: row[6] as String, lot: row[7] as String);
    final cached = await q('SELECT latitude, longitude FROM map_geocodes WHERE address_key = @k AND found',
        {'k': address.key});
    if (cached.isNotEmpty) return (point: GeoPoint(cached.first[0] as double, cached.first[1] as double), confirmed: false);
    final approx = SimulatedMapProvider.approximatePoint(address);
    return approx == null ? null : (point: approx, confirmed: false);
  }

  /// Distância usada na taxa (A-3): o trajeto guardado no cache, senão a aproximada (× 1,3).
  /// Nunca chama a rede, para o carrinho e o pedido darem o mesmo valor.
  static Future<int?> deliveryDistance(QueryFn q, String userId) async {
    final p = await addressPoint(q, userId);
    if (p == null) return null;
    return distanceTo(q, p.point);
  }

  static Future<int> distanceTo(QueryFn q, GeoPoint dest) async {
    final cached = await q('SELECT distance_m FROM map_routes WHERE dest_lat = @lat AND dest_lng = @lng',
        {'lat': _numeric(dest.lat), 'lng': _numeric(dest.lng)});
    if (cached.isNotEmpty) return cached.first[0] as int;
    return SimulatedMapProvider.approximate(PalmasArea.store, dest).distanceMeters;
  }

  static TypedValue<Object> _numeric(double v) => TypedValue(Type.numeric, _round5(v).toStringAsFixed(5));

  /// Trajeto loja → [dest]: cache válido, provedor, ou plano B. `null` = não há caminho.
  Future<ResolvedRoute?> routeTo(QueryFn q, GeoPoint dest) async {
    final store = PalmasArea.store;
    if (provider.simulated) return ResolvedRoute(SimulatedMapProvider.approximate(store, dest), 'fallback');
    final at = now().toUtc();
    final cached = await q('''
      SELECT id, geometry, distance_m, duration_s FROM map_routes
       WHERE dest_lat = @lat AND dest_lng = @lng AND expires_at > @now''',
        {'lat': _numeric(dest.lat), 'lng': _numeric(dest.lng), 'now': at});
    if (cached.isNotEmpty) {
      final row = cached.first;
      final raw = row[1] is String ? jsonDecode(row[1] as String) : row[1];
      final points = [for (final p in raw as List) GeoPoint((p[0] as num).toDouble(), (p[1] as num).toDouble())];
      return ResolvedRoute(
          MapRoute(points: points, distanceMeters: row[2] as int, durationSeconds: row[3] as int), 'cache', row[0] as String);
    }
    final MapRoute? found;
    try {
      found = await _timed(() => provider.route(store, dest));
    } on MapUnavailable {
      // Plano B: não entra no cache, para o real voltar sozinho (R4).
      return ResolvedRoute(SimulatedMapProvider.approximate(store, dest), 'fallback');
    }
    if (found == null) return null;
    final id = 'rt_${_random.nextInt(1 << 32).toRadixString(36)}${at.microsecondsSinceEpoch.toRadixString(36)}';
    final saved = await q('''
      INSERT INTO map_routes (id, dest_lat, dest_lng, geometry, distance_m, duration_s, source, fetched_at, expires_at)
      VALUES (@id, @lat, @lng, @geometry, @distance, @duration, 'osm', @now, @expires)
      ON CONFLICT (dest_lat, dest_lng) DO UPDATE SET geometry = EXCLUDED.geometry, distance_m = EXCLUDED.distance_m,
        duration_s = EXCLUDED.duration_s, fetched_at = EXCLUDED.fetched_at, expires_at = EXCLUDED.expires_at
      RETURNING id''', {
      'id': id,
      'lat': _numeric(dest.lat),
      'lng': _numeric(dest.lng),
      'geometry': TypedValue(Type.jsonb, [for (final p in found.points) [p.lat, p.lng]]),
      'distance': found.distanceMeters,
      'duration': found.durationSeconds,
      'now': at,
      'expires': at.add(Duration(days: cacheDays)),
    });
    return ResolvedRoute(found, 'osm', saved.first[0] as String);
  }

  /// Ponto do endereço com rede (014-B): cache, provedor, ou o aproximado. `fallback` = plano B.
  Future<({GeoPoint? point, String source})> locate(QueryFn q, GeoAddress address) async {
    final at = now().toUtc();
    final cached = await q('SELECT found, latitude, longitude FROM map_geocodes WHERE address_key = @k AND expires_at > @now',
        {'k': address.key, 'now': at});
    if (cached.isNotEmpty) {
      final row = cached.first;
      return (point: row[0] == true ? GeoPoint(row[1] as double, row[2] as double) : null, source: 'cache');
    }
    if (provider.simulated) return (point: SimulatedMapProvider.approximatePoint(address), source: 'fallback');
    GeoPoint? found;
    try {
      found = await _timed(() => provider.geocode(address));
    } on MapUnavailable {
      return (point: SimulatedMapProvider.approximatePoint(address), source: 'fallback');
    }
    await q('''
      INSERT INTO map_geocodes (address_key, found, latitude, longitude, fetched_at, expires_at)
      VALUES (@k, @found, @lat, @lng, @now, @expires)
      ON CONFLICT (address_key) DO UPDATE SET found = EXCLUDED.found, latitude = EXCLUDED.latitude,
        longitude = EXCLUDED.longitude, fetched_at = EXCLUDED.fetched_at, expires_at = EXCLUDED.expires_at''', {
      'k': address.key,
      'found': found != null,
      'lat': found?.lat,
      'lng': found?.lng,
      'now': at,
      'expires': at.add(Duration(days: found != null ? cacheDays : 1)),
    });
    return (point: found ?? SimulatedMapProvider.approximatePoint(address), source: found != null ? 'osm' : 'fallback');
  }

  // ------------------------------------------------------------- etapa e posição

  /// Etapas em que o entregador ainda está na loja / no caminho / no destino (R5, com a 016).
  static const atStore = {'placed', 'preparing', 'awaiting_courier', 'awaiting_payment', 'not_paid'};
  static const onTheWay = {'on_the_way'};

  /// Nome da etapa na tela (016).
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

  /// Fração do trajeto já feita: 0 na loja, pelo tempo na rua (até 95%), 1 no destino.
  static double progress(String status, {DateTime? outAt, required DateTime now, required int durationSeconds}) {
    if (atStore.contains(status)) return 0;
    if (onTheWay.contains(status)) {
      if (outAt == null || durationSeconds <= 0) return 0;
      final f = now.difference(outAt).inMilliseconds / (durationSeconds * 1000);
      return f.clamp(0.0, 0.95);
    }
    return 1;
  }
}
