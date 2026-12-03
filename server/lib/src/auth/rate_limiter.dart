import 'dart:io';

import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/responses.dart';

/// Limites de tentativas (005 research R2 e R3).
///
/// - **Por conta**: chave `user:<id>` quando a conta existe, senão `id:<identificador>`
///   (`login_attempts.identifier`). E-mail e usuário da mesma conta somam juntos; 5 falhas →
///   15 min (`429 account_locked`).
/// - **Por IP** (`ip_attempts`): `login` 20 falhas/15 min, `recovery` 10 pedidos/15 min,
///   `register` 10 contas/1 h, `cep` 30 consultas/1 min (014-A) → `429 too_many_attempts`.
///
/// Contadores com UPSERT atômico (tentativas simultâneas contam certo). O IP vem da conexão;
/// `X-Forwarded-For` é ignorado (não há proxy na demonstração).
class RateLimiter {
  RateLimiter(this.ctx);
  final AppContext ctx;

  static const maxFailedLogins = 5;
  static const lockDuration = Duration(minutes: 15);

  static const scopes = <String, ({int max, Duration window})>{
    'login': (max: 20, window: Duration(minutes: 15)),
    'recovery': (max: 10, window: Duration(minutes: 15)),
    'register': (max: 10, window: Duration(hours: 1)),
    'cep': (max: 30, window: Duration(minutes: 1)),
  };

  /// IP da conexão (ou `local` quando não há conexão, como nos testes com o handler direto).
  static String ipOf(Request request) {
    final info = request.context['shelf.io.connection_info'];
    if (info is HttpConnectionInfo) return info.remoteAddress.address;
    return (request.context['test.ip'] as String?) ?? 'local';
  }

  // ------------------------------------------------------------------ por conta

  /// Segundos de bloqueio restantes da chave, ou `null`.
  Future<int?> accountLockedSeconds(String key) async {
    final now = ctx.now().toUtc();
    final r = await ctx.db.query('SELECT locked_until FROM login_attempts WHERE identifier = @id', {'id': key});
    if (r.isEmpty) return null;
    final until = r.first[0] as DateTime?;
    if (until == null) return null;
    final left = until.toUtc().difference(now);
    if (left <= Duration.zero) {
      await ctx.db.query('DELETE FROM login_attempts WHERE identifier = @id AND locked_until <= @now',
          {'id': key, 'now': now});
      return null;
    }
    return (left.inMilliseconds / 1000).ceil();
  }

  /// Conta a falha; devolve `true` se a conta ficou bloqueada com ela.
  Future<bool> accountFailure(String key) async {
    final now = ctx.now().toUtc();
    final r = await ctx.db.query('''
      INSERT INTO login_attempts AS a (identifier, failed_attempts, locked_until, updated_at)
      VALUES (@id, 1, NULL, @now)
      ON CONFLICT (identifier) DO UPDATE
         SET failed_attempts = a.failed_attempts + 1,
             locked_until = CASE WHEN a.failed_attempts + 1 >= @max THEN @until ELSE a.locked_until END,
             updated_at = @now
      RETURNING failed_attempts''', {'id': key, 'now': now, 'max': maxFailedLogins, 'until': now.add(lockDuration)});
    return (r.first[0] as int) >= maxFailedLogins;
  }

  Future<void> accountClear(String key) =>
      ctx.db.query('DELETE FROM login_attempts WHERE identifier = @id', {'id': key});

  // --------------------------------------------------------------------- por IP

  /// Segundos de bloqueio restantes do IP no escopo, ou `null`.
  Future<int?> ipLockedSeconds(String ip, String scope) async {
    final now = ctx.now().toUtc();
    final r = await ctx.db.query('SELECT locked_until FROM ip_attempts WHERE ip = @ip AND scope = @scope',
        {'ip': ip, 'scope': scope});
    if (r.isEmpty) return null;
    final until = r.first[0] as DateTime?;
    if (until == null) return null;
    final left = until.toUtc().difference(now);
    if (left <= Duration.zero) {
      await ctx.db.query('DELETE FROM ip_attempts WHERE ip = @ip AND scope = @scope', {'ip': ip, 'scope': scope});
      return null;
    }
    return (left.inMilliseconds / 1000).ceil();
  }

  /// Conta uma falha (login) ou um uso (recovery, register, cep) do IP. A janela recomeça quando
  /// passa do tempo. Devolve `true` quando este evento estourou o limite (o IP fica bloqueado pelo
  /// tamanho da janela).
  Future<bool> ipHit(String ip, String scope) async {
    final rule = scopes[scope]!;
    final now = ctx.now().toUtc();
    final r = await ctx.db.query('''
      INSERT INTO ip_attempts AS a (ip, scope, failures, window_start, locked_until)
      VALUES (@ip, @scope, 1, @now, NULL)
      ON CONFLICT (ip, scope) DO UPDATE
         SET failures = CASE WHEN a.window_start <= @windowEdge THEN 1 ELSE a.failures + 1 END,
             window_start = CASE WHEN a.window_start <= @windowEdge THEN @now ELSE a.window_start END,
             locked_until = CASE
               WHEN a.window_start > @windowEdge AND a.failures + 1 > @max THEN @until
               ELSE a.locked_until END
      RETURNING failures''', {
      'ip': ip,
      'scope': scope,
      'now': now,
      'windowEdge': now.subtract(rule.window),
      'max': rule.max,
      'until': now.add(rule.window),
    });
    return (r.first[0] as int) > rule.max;
  }

  // ------------------------------------------------------------------ respostas

  static Response accountLocked(int seconds) => apiError(
        429,
        'account_locked',
        lockedMessage(seconds),
        details: {'retryAfterSeconds': seconds},
      );

  /// O texto é o mesmo do bloqueio da conta (R2).
  static Response tooManyAttempts(int seconds) => apiError(
        429,
        'too_many_attempts',
        lockedMessage(seconds),
        details: {'retryAfterSeconds': seconds},
      );

  static String lockedMessage(int seconds) {
    final minutes = (seconds / 60).ceil().clamp(1, 1440);
    return 'Muitas tentativas. Tente novamente em $minutes ${minutes == 1 ? 'minuto' : 'minutos'}.';
  }
}
