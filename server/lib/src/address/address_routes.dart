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
        lookup = await ctx.cepProvider.lookup(cep);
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
                NULL, NULL, 'pending', @source, @now)
        ON CONFLICT (user_id) DO UPDATE SET cep = EXCLUDED.cep, street = EXCLUDED.street,
          district = EXCLUDED.district, block = EXCLUDED.block, lot = EXCLUDED.lot,
          complement = EXCLUDED.complement, reference = EXCLUDED.reference, latitude = NULL, longitude = NULL,
          point_status = 'pending', cep_source = EXCLUDED.cep_source, updated_at = EXCLUDED.updated_at'''), parameters: {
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
      });
      // Onda 1: o pedido ainda lê address_title/address_line (até a 007, onda 4). Pedidos já
      // feitos guardam uma cópia e não mudam (FR-013).
      await tx.execute(Sql.named('UPDATE users SET address_title = @t, address_line = @l WHERE id = @u'),
          parameters: {'t': 'Casa', 'l': formatAddress(block, street, lot, district), 'u': request.userId});
    });
    final user = await userJson(ctx, request.userId);
    return jsonOk(user['deliveryAddress']!);
  }

  Response _invalidCep() => apiError(422, 'invalid_cep', 'Informe um CEP com 8 dígitos.');
  Response _outside() => apiError(422, 'outside_service_area', 'Entregamos apenas em Palmas - TO.');
}
