import 'package:postgres/postgres.dart' show Sql;
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../auth/rate_limiter.dart';
import '../auth/users.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../validation/validator.dart';
import 'cep_provider.dart';
import '../map/map_provider.dart';
import '../map/map_routes.dart';
import '../map/palmas_area.dart';
import '../map/route_math.dart';
import '../orders/pricing.dart';

/// Endereço de entrega (014-A): `GET /cep/{cep}` e `PUT /me/address`. Só Palmas-TO.
class AddressRoutes {
  AddressRoutes(this.ctx) : limiter = RateLimiter(ctx);
  final AppContext ctx;
  final RateLimiter limiter;

  static const foundTtl = Duration(days: 30);
  static const notFoundTtl = Duration(days: 1);

  Future<Response> cep(Request request, String raw) async {
    final limited = await _limit(request);
    if (limited != null) return limited;
    final cep = Validator.normalizeCep(Uri.decodeComponent(raw));
    if (cep == null) return _invalidCep();
    final result = await resolve(cep);
    if (result.error != null) return result.error!;
    return jsonOk(result.json!);
  }

  /// Limite de 30 consultas por minuto por conta (o escopo `cep` usa a conta como chave).
  Future<Response?> _limit(Request request) async {
    final key = 'user:${request.userId}';
    final locked = await limiter.ipLockedSeconds(key, 'cep');
    if (locked != null) return RateLimiter.tooManyAttempts(locked);
    if (await limiter.ipHit(key, 'cep')) {
      return RateLimiter.tooManyAttempts(RateLimiter.scopes['cep']!.window.inSeconds);
    }
    return null;
  }

  /// Cache → provedor → plano B. Devolve o JSON do `CepResult` ou a resposta de erro.
  Future<({Map<String, Object?>? json, Response? error})> resolve(String cep) async {
    final now = ctx.now().toUtc();
    final cached = await ctx.db.query(
        'SELECT found, street, district, city, state FROM cep_lookups WHERE cep = @cep AND expires_at > @now',
        {'cep': cep, 'now': now});
    CepLookup lookup;
    String source;
    if (cached.isNotEmpty) {
      final r = cached.first;
      lookup = r[0] as bool
          ? CepLookup.found(city: r[3] as String, state: r[4] as String, street: r[1] as String?, district: r[2] as String?)
          : const CepLookup.notFound();
      source = 'cache';
    } else {
      try {
        final watch = Stopwatch()..start();
        try {
          lookup = await ctx.cepProvider.lookup(cep);
        } on CepUnavailable {
          ctx.metrics.reportExternal('cep', 'fallback', latencyMs: watch.elapsedMilliseconds); // 027
          rethrow;
        }
        final ms = watch.elapsedMilliseconds;
        ctx.metrics.reportExternal('cep', ms > 1000 ? 'slow' : 'ok', latencyMs: ms); // 027
        source = 'viacep';
        await ctx.db.query('''
          INSERT INTO cep_lookups (cep, found, street, district, city, state, fetched_at, expires_at)
          VALUES (@cep, @found, @street, @district, @city, @state, @now, @expires)
          ON CONFLICT (cep) DO UPDATE SET found = EXCLUDED.found, street = EXCLUDED.street,
            district = EXCLUDED.district, city = EXCLUDED.city, state = EXCLUDED.state,
            fetched_at = EXCLUDED.fetched_at, expires_at = EXCLUDED.expires_at''', {
          'cep': cep,
          'found': lookup.found,
          'street': lookup.street,
          'district': lookup.district,
          'city': lookup.city,
          'state': lookup.state,
          'now': now,
          'expires': now.add(lookup.found ? foundTtl : notFoundTtl),
        });
        ctx.log('${now.toIso8601String()} consulta de CEP ao serviço (resultado guardado)');
      } on CepUnavailable {
        // Plano B (FR-009): sem tela de fora do ar; faixa de Palmas, rua e setor pelo cliente.
        ctx.log('${now.toIso8601String()} serviço de CEP não respondeu: plano B');
        if (!SimulatedCepProvider.inPalmasRange(cep)) return (json: null, error: _outside());
        return (
          json: <String, Object?>{'cep': cep, 'street': null, 'district': null, 'city': 'Palmas', 'state': 'TO', 'source': 'fallback'},
          error: null,
        );
      }
    }
    if (!lookup.found) {
      return (json: null, error: apiError(404, 'cep_not_found', 'CEP não encontrado. Confira os números.'));
    }
    if (!_isPalmas(lookup.city!, lookup.state!)) return (json: null, error: _outside());
    return (
      json: <String, Object?>{
        'cep': cep,
        'street': lookup.street,
        'district': lookup.district,
        'city': 'Palmas',
        'state': 'TO',
        'source': source,
      },
      error: null,
    );
  }

  static bool _isPalmas(String city, String state) => city.trim().toLowerCase() == 'palmas' && state.trim().toUpperCase() == 'TO';

  Future<Response> save(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final cep = Validator.normalizeCep(body['cep']);
    if (cep == null) return _invalidCep();
    final problems = Validator.address(body);
    if (problems.isNotEmpty) return validationError(problems);
    final limited = await _limit(request);
    if (limited != null) return limited;
    final result = await resolve(cep);
    if (result.error != null) return result.error!;
    final source = result.json!['source'] == 'fallback' ? 'fallback' : 'viacep';

    // 014-B: ponto confirmado no mapa (opcional). Fora de Palmas ou sem trajeto → 422.
    GeoPoint? point;
    if (body['point'] != null) {
      final p = parsePoint(body['point']);
      if (p.error != null) return p.error!;
      point = p.point!;
      if (!PalmasArea.contains(point)) return _outside();
      if (await ctx.mapService.routeTo(ctx.db.query, point) == null) return _noRoute();
    }

    String text(String key) => (body[key] as String).trim();
    String? optional(String key) {
      final v = body[key];
      return v is String && v.trim().isNotEmpty ? v.trim() : null;
    }

    final street = text('street');
    final district = text('district');
    final block = text('block');
    final lot = text('lot');
    final now = ctx.now().toUtc();
    await ctx.db.transaction((tx) async {
      await tx.execute(Sql.named('''
        INSERT INTO addresses (user_id, cep, street, district, block, lot, complement, reference, city, state,
                               latitude, longitude, point_status, cep_source, updated_at)
        VALUES (@u, @cep, @street, @district, @block, @lot, @complement, @reference, 'Palmas', 'TO',
                @lat, @lng, @status, @source, @now)
        ON CONFLICT (user_id) DO UPDATE SET cep = EXCLUDED.cep, street = EXCLUDED.street,
          district = EXCLUDED.district, block = EXCLUDED.block, lot = EXCLUDED.lot,
          complement = EXCLUDED.complement, reference = EXCLUDED.reference, latitude = EXCLUDED.latitude, longitude = EXCLUDED.longitude,
          point_status = EXCLUDED.point_status, cep_source = EXCLUDED.cep_source, updated_at = EXCLUDED.updated_at'''), parameters: {
        'u': request.userId,
        'cep': cep,
        'street': street,
        'district': district,
        'block': block,
        'lot': lot,
        'complement': optional('complement'),
        'reference': optional('reference'),
        'source': source,
        'now': now,
        'lat': point?.lat,
        'lng': point?.lng,
        'status': point == null ? 'pending' : 'confirmed',
      });
      // Onda 1: o pedido ainda lê address_title/address_line (até a 007, onda 4). Pedidos já
      // feitos guardam uma cópia e não mudam (FR-013).
      await tx.execute(Sql.named('UPDATE users SET address_title = @t, address_line = @l WHERE id = @u'),
          parameters: {'t': 'Casa', 'l': formatAddress(block, street, lot, district), 'u': request.userId});
    });
    final user = await userJson(ctx, request.userId);
    return jsonOk(user['deliveryAddress']!);
  }

  // ------------------------------------------------------------ 014-B (1.4.0)

  /// Ponto vindo do cliente: `{lat, lng}` numéricos e finitos. Devolve o ponto ou o erro 400.
  static ({GeoPoint? point, Response? error}) parsePoint(Object? raw) {
    if (raw is! Map || raw['lat'] is! num || raw['lng'] is! num) {
      return (point: null, error: validationError([Validator.field('point', 'format')]));
    }
    final lat = (raw['lat'] as num).toDouble(), lng = (raw['lng'] as num).toDouble();
    if (!lat.isFinite || !lng.isFinite || lat.abs() > 90 || lng.abs() > 180) {
      return (point: null, error: validationError([Validator.field('point', 'range')]));
    }
    return (point: GeoPoint(lat, lng), error: null);
  }

  String? get _tiles {
    final t = ctx.config.mapTileUrl;
    return ctx.mapService.provider.simulated || t.isEmpty ? null : t;
  }

  /// `POST /me/address/locate`: ponto provável do endereço, sem gravar nada.
  Future<Response> locate(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final cep = Validator.normalizeCep(body['cep']);
    if (cep == null) return _invalidCep();
    final problems = Validator.address(body);
    if (problems.isNotEmpty) return validationError(problems);
    final limited = await _limit(request);
    if (limited != null) return limited;
    final result = await resolve(cep);
    if (result.error != null) return result.error!;
    final address = GeoAddress(
      cep: cep,
      street: (body['street'] as String).trim(),
      district: (body['district'] as String).trim(),
      block: (body['block'] as String).trim(),
      lot: (body['lot'] as String).trim(),
    );
    final located = await ctx.mapService.locate(ctx.db.query, address);
    final found = located.point != null && located.source != 'fallback' && PalmasArea.contains(located.point!);
    final point = found ? located.point! : (SimulatedMapProvider.approximatePoint(address) ?? PalmasArea.store);
    final tiles = _tiles;
    return jsonOk({
      'point': point.toJson(),
      'found': found,
      'source': located.source,
      'tileUrl': tiles,
      'attribution': tiles == null ? null : MapRoutes.attribution,
    });
  }

  /// `POST /me/address/preview`: trajeto, distância e taxa até o ponto, sem gravar nada.
  Future<Response> preview(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final p = parsePoint(parsed.json!['point']);
    if (p.error != null) return p.error!;
    final limited = await _limit(request);
    if (limited != null) return limited;
    final point = p.point!;
    if (!PalmasArea.contains(point)) return _outside();
    final resolved = await ctx.mapService.routeTo(ctx.db.query, point);
    if (resolved == null) return _noRoute();
    final r = await ctx.db.query("SELECT key, value FROM settings WHERE key LIKE 'delivery_fee%'");
    final rule = DeliveryFeeRule.fromSettings({for (final row in r) row[0] as String: row[1] as String});
    final route = resolved.route;
    return jsonOk({
      'destination': point.toJson(),
      'route': {
        'points': [for (final x in route.points) x.toJson()],
        'distanceMeters': route.distanceMeters,
        'durationSeconds': route.durationSeconds,
      },
      'distanceMeters': route.distanceMeters,
      'deliveryFee': rule.chargedCents(route.distanceMeters) / 100,
      'source': resolved.source,
    });
  }

  Response _noRoute() =>
      apiError(422, 'no_route', 'Não achamos um caminho até este ponto. Arraste o pino para a rua.');

  Response _invalidCep() => apiError(422, 'invalid_cep', 'Informe um CEP com 8 dígitos.');
  Response _outside() => apiError(422, 'outside_service_area', 'Entregamos apenas em Palmas - TO.');
}
