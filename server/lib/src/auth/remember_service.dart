import 'package:shelf/shelf.dart';

import '../app_context.dart';
import 'session_service.dart';

/// Lembrete do aparelho ("conta lembrada", 005 research R1).
///
/// 32 bytes aleatórios, guardado só como SHA-256 em `remembered_devices`, válido por
/// `REMEMBER_TTL_DAYS`. Gira a cada `resume`; um lembrete já girado usado de novo revoga o aparelho
/// (sinal de cópia). Na web vai no cookie `cs_remember` (`HttpOnly; SameSite=Strict;
/// Path=/v1/auth`); no celular, no corpo (`"remember": "body"`).
class RememberService {
  RememberService(this.ctx);
  final AppContext ctx;

  static const cookieName = 'cs_remember';

  /// Cria o lembrete ligado à sessão e devolve o valor puro.
  Future<String> create({required String userId, required String sessionToken, required String loginHint}) async {
    final token = SessionService.randomToken();
    final now = ctx.now().toUtc();
    await ctx.db.query('''
      INSERT INTO remembered_devices (id, user_id, token_hash, previous_hash, session_token_hash, login_hint,
                                      created_at, last_used_at, expires_at, revoked_at)
      VALUES (@id, @user, @hash, NULL, @session, @hint, @now, @now, @expires, NULL)''', {
      'id': SessionService.randomToken(12),
      'user': userId,
      'hash': SessionService.hashToken(token),
      'session': SessionService.hashToken(sessionToken),
      'hint': loginHint.length > 254 ? loginHint.substring(0, 254) : loginHint,
      'now': now,
      'expires': now.add(ctx.config.rememberTtl),
    });
    return token;
  }

  /// O aparelho do lembrete, se ativo. Lembrete já girado → revoga o aparelho (e a sessão) e
  /// devolve `null` (`404 remembered_not_found`).
  Future<RememberedDevice?> find(String? token) async {
    if (token == null || token.isEmpty || token.length > 100) return null;
    final hash = SessionService.hashToken(token);
    final now = ctx.now().toUtc();
    final rows = await ctx.db.query('''
      SELECT id, user_id, session_token_hash, login_hint
        FROM remembered_devices
       WHERE token_hash = @hash AND revoked_at IS NULL AND expires_at > @now''', {'hash': hash, 'now': now});
    if (rows.isNotEmpty) {
      final r = rows.first;
      return RememberedDevice(r[0] as String, r[1] as String, r[2] as String?, r[3] as String);
    }
    // Reuso de um lembrete antigo: alguém copiou. Esquece o aparelho.
    final reused = await ctx.db.query(
        'SELECT id, session_token_hash FROM remembered_devices WHERE previous_hash = @hash AND revoked_at IS NULL',
        {'hash': hash});
    for (final r in reused) {
      await revokeDevice(r[0] as String);
      await ctx.sessions.revokeHash(r[1] as String?);
      ctx.log('${now.toIso8601String()} lembrete reutilizado: aparelho esquecido');
    }
    return null;
  }

  /// Gira o lembrete e liga a sessão nova. Devolve o lembrete novo.
  Future<String> rotate(RememberedDevice device, {required String sessionToken}) async {
    final token = SessionService.randomToken();
    final now = ctx.now().toUtc();
    await ctx.db.query('''
      UPDATE remembered_devices
         SET previous_hash = token_hash, token_hash = @hash, session_token_hash = @session,
             last_used_at = @now, expires_at = @expires
       WHERE id = @id''', {
      'id': device.id,
      'hash': SessionService.hashToken(token),
      'session': SessionService.hashToken(sessionToken),
      'now': now,
      'expires': now.add(ctx.config.rememberTtl),
    });
    return token;
  }

  Future<void> revokeDevice(String id) => ctx.db.query(
      'UPDATE remembered_devices SET revoked_at = @now WHERE id = @id AND revoked_at IS NULL',
      {'id': id, 'now': ctx.now().toUtc()});

  /// Esquece os aparelhos ligados à sessão (logout).
  Future<void> revokeForSession(String sessionToken) => ctx.db.query(
      'UPDATE remembered_devices SET revoked_at = @now WHERE session_token_hash = @hash AND revoked_at IS NULL',
      {'hash': SessionService.hashToken(sessionToken), 'now': ctx.now().toUtc()});

  // ------------------------------------------------------------------- cookie

  /// Lembrete do pedido: corpo (`rememberToken`) ou cookie.
  static String? tokenFrom(Request request, Map<String, dynamic>? body) {
    final fromBody = body?['rememberToken'];
    if (fromBody is String && fromBody.isNotEmpty) return fromBody;
    final cookie = request.headers['cookie'];
    if (cookie == null) return null;
    for (final part in cookie.split(';')) {
      final i = part.indexOf('=');
      if (i <= 0) continue;
      if (part.substring(0, i).trim() == cookieName) return part.substring(i + 1).trim();
    }
    return null;
  }

  String setCookie(String token) =>
      '$cookieName=$token; HttpOnly; SameSite=Strict; Path=/v1/auth; Max-Age=${ctx.config.rememberTtl.inSeconds}'
      '${ctx.config.cookieSecure ? '; Secure' : ''}';

  String clearCookie() =>
      '$cookieName=; HttpOnly; SameSite=Strict; Path=/v1/auth; Max-Age=0${ctx.config.cookieSecure ? '; Secure' : ''}';
}

class RememberedDevice {
  RememberedDevice(this.id, this.userId, this.sessionTokenHash, this.loginHint);
  final String id;
  final String userId;
  final String? sessionTokenHash;
  final String loginHint;
}
