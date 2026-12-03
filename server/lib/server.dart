/// Servidor de demonstração do Coffee Shop (spec 002). Contrato 1.0.0.
library;

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'src/app_context.dart';
import 'src/auth/auth_routes.dart';
import 'src/auth/password_hasher.dart';
import 'src/auth/session_service.dart';
import 'src/catalog/catalog_routes.dart';
import 'src/config.dart';
import 'src/db/database.dart';
import 'src/demo/demo_routes.dart';
import 'src/health/health_routes.dart';
import 'src/http/auth.dart';
import 'src/http/body_limit.dart';
import 'src/http/contract_version.dart';
import 'src/http/cors.dart';
import 'src/http/debug_delay.dart';
import 'src/http/error_boundary.dart';
import 'src/http/json_only.dart';
import 'src/http/request_log.dart';
import 'src/http/responses.dart';
import 'src/orders/order_routes.dart';
import 'src/seed/seed_base.dart';

export 'src/app_context.dart';
export 'src/auth/password_hasher.dart';
export 'src/auth/session_service.dart';
export 'src/config.dart';
export 'src/db/database.dart';
export 'src/seed/seed_base.dart';

/// Caminhos conhecidos da API (sem `/v1`), para separar `404` de `405` e saber quem pede sessão.
final _known = <RegExp>[
  for (final p in const [
    r'health',
    r'auth/login',
    r'auth/logout',
    r'me',
    r'categories',
    r'products',
    r'products/[^/]+',
    r'promotions',
    r'orders',
    r'orders/quote',
    r'orders/[^/]+',
    r'demo/orders/[^/]+/advance',
    r'demo/reset',
  ])
    RegExp('^v1/$p\$'),
];

/// Rotas públicas (método + caminho). As demais rotas conhecidas pedem sessão.
const _public = {'GET v1/health', 'POST v1/auth/login', 'POST v1/demo/reset'};

bool _isKnown(String path) => _known.any((r) => r.hasMatch(path));

/// Monta o handler completo na ordem da 002 research S2:
/// log → erro → CORS → versão → atraso → limite de corpo → JSON → sessão → rotas.
Handler buildHandler(AppContext ctx) {
  final auth = AuthRoutes(ctx);
  final catalog = CatalogRoutes(ctx);
  final orders = OrderRoutes(ctx);
  final health = HealthRoutes(ctx);
  final demo = DemoRoutes(ctx, SeedBase(ctx.db, ctx.hasher));

  final router = Router(notFoundHandler: (Request request) {
    return _isKnown(request.url.path)
        ? apiError(405, 'method_not_allowed', 'Método não permitido nesta rota.')
        : apiError(404, 'not_found', 'Rota não encontrada.');
  })
    ..get('/v1/health', health.health)
    ..post('/v1/auth/login', auth.login)
    ..post('/v1/auth/logout', auth.logout)
    ..get('/v1/me', auth.me)
    ..get('/v1/categories', catalog.categories)
    ..get('/v1/products', catalog.products)
    ..get('/v1/products/<id>', catalog.product)
    ..get('/v1/promotions', catalog.promotions)
    ..post('/v1/orders/quote', orders.quote)
    ..post('/v1/orders', orders.create)
    ..get('/v1/orders/<id>', orders.get)
    ..post('/v1/demo/orders/<id>/advance', orders.advance)
    ..post('/v1/demo/reset', demo.reset);

  return const Pipeline()
      .addMiddleware(requestLog(out: ctx.log))
      .addMiddleware(errorBoundary(out: ctx.log))
      .addMiddleware(cors())
      .addMiddleware(contractVersion())
      .addMiddleware(debugDelay(ctx.config.debugDelay, demoMode: ctx.config.demoMode))
      .addMiddleware(bodyLimit())
      .addMiddleware(jsonOnly())
      .addMiddleware(requireSession(
        sessions: ctx.sessions,
        log: ctx.log,
        needsSession: (r) {
          final path = r.url.path;
          return _isKnown(path) && !_public.contains('${r.method} $path');
        },
      ))
      .addHandler(router.call);
}

/// Cria o contexto padrão a partir da configuração.
AppContext createContext(Config config, {DateTime Function()? now, void Function(String)? log}) {
  final clock = now ?? DateTime.now;
  final db = Database(config);
  return AppContext(
    config: config,
    db: db,
    hasher: PasswordHasher(cost: config.bcryptCost),
    sessions: SessionService(db, ttl: config.sessionTtl, now: clock),
    now: clock,
    log: log ?? print,
  );
}
