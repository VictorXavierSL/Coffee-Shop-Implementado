import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/auth.dart';
import '../courier/courier_routes.dart';
import '../http/responses.dart';
import '../validation/validator.dart';
import 'map_provider.dart';
import 'map_service.dart';
import 'palmas_area.dart';
import 'route_math.dart';

/// `GET /orders/{id}/map` (008, contrato 1.4.0): só do dono; falha do serviço de mapa nunca é
/// erro (`source: fallback`, FR-011).
class MapRoutes {
  MapRoutes(this.ctx);
  final AppContext ctx;

  static const attribution = '© colaboradores do OpenStreetMap';

  Future<Response> orderMap(Request request, String id) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    final r = await ctx.db.query('''
      SELECT o.status, o.delivery_type, o.dest_lat, o.dest_lng, o.out_for_delivery_at, o.courier_name
        FROM orders o WHERE o.id = @id AND o.user_id = @user''', {'id': id, 'user': request.userId});
    if (r.isEmpty) return apiError(404, 'order_not_found', 'Pedido não encontrado.');
    final row = r.first;
    final status = row[0] as String;
    final delivery = row[1] == 'deliver';
    final now = ctx.now().toUtc();
    final store = PalmasArea.store;
    final service = ctx.mapService;

    if (!delivery) {
      final source = service.provider.simulated ? 'fallback' : 'osm';
      return jsonOk(_json(id, delivery: false, status: status, destination: null, route: null, courier: null,
          eta: null, source: source));
    }

    var dest = row[2] != null && row[3] != null ? GeoPoint(row[2] as double, row[3] as double) : null;
    dest ??= (await MapService.addressPoint(ctx.db.query, request.userId))?.point ?? store;
    final resolved = await service.routeTo(ctx.db.query, dest) ??
        ResolvedRoute(SimulatedMapProvider.approximate(store, dest), 'fallback');
    final route = resolved.route;
    final fraction = MapService.progress(status,
        outAt: row[4] as DateTime?, now: now, durationSeconds: route.durationSeconds);
    // 028 R4: o ponto real do GPS com menos de 30 s; senão, a posição simulada pelo trajeto (plano B).
    final gps = const {'on_the_way', 'at_door'}.contains(status) ? await CourierRoutes.recentPosition(ctx.db.query, id, now) : null;
    final position = gps ?? RouteMath.pointAt(route.points, fraction);
    final showCourier = row[5] != null && status != 'cancelled';
    final eta = fraction >= 1 || status == 'cancelled' ? null : ((1 - fraction) * route.durationSeconds / 60).ceil();
    return jsonOk(_json(id,
        delivery: true,
        status: status,
        destination: dest,
        route: route,
        courier: showCourier ? {'name': row[5], 'position': position.toJson(), 'source': gps == null ? 'simulated' : 'gps'} : null,
        eta: eta,
        source: resolved.source));
  }

  Map<String, Object?> _json(
    String id, {
    required bool delivery,
    required String status,
    required GeoPoint? destination,
    required MapRoute? route,
    required Map<String, Object?>? courier,
    required int? eta,
    required String source,
  }) {
    final tiles = ctx.config.mapTileUrl;
    final tileUrl = source == 'fallback' || tiles.isEmpty ? null : tiles;
    return {
      'orderId': id,
      'deliveryType': delivery ? 'deliver' : 'pick_up',
      'store': PalmasArea.store.toJson(),
      'destination': destination?.toJson(),
      'route': route == null
          ? null
          : {
              'points': [for (final p in route.points) p.toJson()],
              'distanceMeters': route.distanceMeters,
              'durationSeconds': route.durationSeconds,
            },
      'courier': courier,
      'stage': status,
      'stageLabel': MapService.stageLabel(status, delivery: delivery),
      'etaMinutes': eta,
      'source': source,
      'tileUrl': tileUrl,
      'attribution': tileUrl == null ? null : attribution,
    };
  }
}
