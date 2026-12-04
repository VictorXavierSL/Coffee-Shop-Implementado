import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../auth/rate_limiter.dart';
import '../http/auth.dart';
import '../http/request_log.dart';
import '../http/responses.dart';
import 'audit_log.dart';

/// Portão de ADM (024 R1–R2, R6): o papel é lido do banco em toda chamada, nunca do token.
class AdminGuard {
  AdminGuard(this.ctx) : limiter = RateLimiter(ctx);

  final AppContext ctx;
  final RateLimiter limiter;

  static Response forbidden() => apiError(403, 'forbidden', 'Acesso negado.');

  static Response reauthRequired() =>
      apiError(403, 'reauth_required', 'Confirme sua senha para concluir esta ação.');

  /// Papel atual da conta, ou `null` se ela não existe mais.
  Future<String?> roleOf(String userId) async {
    final r = await ctx.db.query('SELECT role FROM users WHERE id = @id', {'id': userId});
    return r.isEmpty ? null : r.first[0] as String;
  }

  /// Grava a tentativa negada (FR-007) e devolve a recusa genérica.
  Future<Response> deny(Request request, String userId, String? role) async {
    await ctx.db.query('''
      INSERT INTO access_denials (user_id, role, method, path, created_at)
      VALUES (@user, @role, @method, @path, @now)''', {
      'user': userId,
      'role': role,
      'method': request.method,
      'path': '/${request.url.path}'.length > 200 ? '/${request.url.path}'.substring(0, 200) : '/${request.url.path}',
      'now': ctx.now().toUtc(),
    });
    ctx.log('${utc(DateTime.now())} acesso de ADM negado ${request.method} ${safeLogText('/${request.url.path}')}');
    return forbidden();
  }

  /// Middleware das rotas `/admin/*`: só passa conta com papel `adm`.
  Middleware requireAdmin({required bool Function(Request request) applies}) => (inner) => (request) async {
        if (!applies(request)) return inner(request);
        final userId = request.userId;
        final role = await roleOf(userId);
        if (role != 'adm') return deny(request, userId, role);
        return inner(request.change(context: {'adminId': userId}));
      };

  /// Senha de novo nas ações sensíveis (FR-008, A-1: a cada ação). Cabeçalho `X-Admin-Password`,
  /// conferido com o hash e com o limitador da 010 (`pwd:<id>`, 5 erros → `429`).
  /// Devolve `null` quando a senha confere.
  Future<Response?> reauth(Request request) async {
    final userId = request.userId;
    final key = 'pwd:$userId';
    final locked = await limiter.accountLockedSeconds(key);
    if (locked != null) return RateLimiter.accountLocked(locked);
    final given = request.headers['x-admin-password'];
    if (given == null || given.isEmpty || given.length > 72) return reauthRequired();
    final r = await ctx.db.query('SELECT password_hash FROM users WHERE id = @id', {'id': userId});
    final hash = r.isEmpty ? null : r.first[0] as String?;
    final ok = hash == null ? ctx.hasher.verifyDummy(given) : ctx.hasher.verify(given, hash);
    if (!ok) {
      if (await limiter.accountFailure(key)) return RateLimiter.accountLocked(RateLimiter.lockDuration.inSeconds);
      return reauthRequired();
    }
    await limiter.accountClear(key);
    return null;
  }

  /// Rotas `/demo/*` (FR-013): exigem papel ADM, além do `DEMO_MODE`. A operação sobre um pedido
  /// age em nome do dono do pedido (as rotas de demonstração já conferem o dono) e, se der certo,
  /// entra no registro como `demo.<operação>`.
  Middleware demoGuard({required bool Function(Request request) applies}) => (inner) => (request) async {
        if (!applies(request)) return inner(request);
        if (!ctx.config.demoMode) return demoDisabled();
        final adminId = request.userId;
        final role = await roleOf(adminId);
        if (role != 'adm') return deny(request, adminId, role);
        final segments = request.url.pathSegments; // v1, demo, ...
        String? orderId;
        if (segments.length >= 4 && (segments[2] == 'orders' || segments[2] == 'pix')) orderId = segments[3];
        var forwarded = request.change(context: {'adminId': adminId});
        if (orderId != null) {
          final owner = await ctx.db.query('SELECT user_id FROM orders WHERE id = @id', {'id': orderId});
          if (owner.isEmpty || owner.first[0] == null) {
            return apiError(404, 'order_not_found', 'Pedido não encontrado.');
          }
          forwarded = request.change(context: {'adminId': adminId, 'userId': owner.first[0]! as String});
        }
        final response = await inner(forwarded);
        if (response.statusCode < 400) {
          await AuditLog.record(ctx.db.query,
              adminId: adminId,
              action: 'demo.${demoAction(segments)}',
              targetType: orderId == null ? 'system' : 'order',
              targetId: orderId,
              now: ctx.now());
        }
        return response;
      };

  /// `v1/demo/orders/<id>/pix/settle` → `pix_settle`; `v1/demo/deliveries/sweep` → `deliveries_sweep`.
  static String demoAction(List<String> segments) {
    final rest = segments.skip(2).toList();
    final parts = (rest.length >= 2 && (rest[0] == 'orders' || rest[0] == 'pix'))
        ? [if (rest[0] == 'pix') 'pix', ...rest.skip(2)]
        : rest;
    final name = parts.join('_').replaceAll(RegExp('[^a-z_]'), '');
    return name.isEmpty ? 'operation' : name;
  }
}
