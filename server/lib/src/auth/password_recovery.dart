import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../app_context.dart';
import 'mailer.dart';
import 'rate_limiter.dart';
import 'session_service.dart';

/// Recuperação de senha com código (005 research R7, FR-020 a FR-023).
///
/// - Código de 6 dígitos de gerador seguro, guardado como SHA-256(sal + código), 15 min, uso
///   único, 5 tentativas; pedir outro invalida o anterior; pedidos com menos de 60 s do anterior
///   são ignorados (com a mesma resposta).
/// - Conta só de Google/Apple recebe no "e-mail" a orientação de entrar pelo provedor.
/// - Sucesso: troca o hash, encerra todas as sessões e lembretes e zera o contador de tentativas.
class PasswordRecovery {
  PasswordRecovery(this.ctx, {Mailer? mailer}) : mailer = mailer ?? mailerFor(ctx);
  final AppContext ctx;
  final Mailer mailer;

  static const codeTtl = Duration(minutes: 15);
  static const minInterval = Duration(seconds: 60);
  static const maxAttempts = 5;
  static const forgotMessage = 'Se existir uma conta, enviamos um código.';
  static final _random = Random.secure();

  static String _hash(String salt, String code) => sha256.convert(utf8.encode('$salt:$code')).toString();

  /// Conta do identificador (e-mail ou usuário), ou `null`. `canSetPassword`: tem senha, ou é conta
  /// de equipe (ADM, entregador) sem senha, que recebe o código para criar uma (024 FR-002b).
  Future<({String id, String email, String provider, bool hasPassword, bool canSetPassword})?> findAccount(
      String identifier) async {
    final column = identifier.contains('@') ? 'email' : 'lower(username)';
    final rows = await ctx.db.query(
        'SELECT id, email, provider, password_hash IS NOT NULL, role FROM users WHERE $column = @v', {'v': identifier});
    if (rows.isEmpty) return null;
    final r = rows.first;
    final hasPassword = r[3] as bool;
    return (
      id: r[0] as String,
      email: r[1] as String,
      provider: r[2] as String,
      hasPassword: hasPassword,
      canSetPassword: hasPassword || const {'adm', 'entregador'}.contains(r[4]),
    );
  }

  /// Pede o código. Nunca diz se a conta existe.
  Future<void> request(String identifier) async {
    final account = await findAccount(identifier);
    if (account == null) return;
    final now = ctx.now().toUtc();

    final last = await ctx.db.query(
        'SELECT requested_at FROM password_resets WHERE user_id = @u ORDER BY requested_at DESC LIMIT 1',
        {'u': account.id});
    if (last.isNotEmpty && now.difference((last.first[0] as DateTime).toUtc()) < minInterval) return;

    if (!account.canSetPassword) {
      final name = account.provider == 'apple' ? 'Apple' : 'Google';
      await mailer.send(
        userId: account.id,
        to: account.email,
        subject: 'Sua conta Coffee Shop entra pelo $name',
        body: 'Esta conta não tem senha: ela entra pelo botão "Continuar com $name". '
            'Se não foi você que pediu, ignore este e-mail.',
      );
      // Marca o pedido para valer o intervalo de 60 s também aqui.
      await _insert(account.id, now);
      return;
    }

    final code = (_random.nextInt(900000) + 100000).toString();
    await ctx.db.query('UPDATE password_resets SET used_at = @now WHERE user_id = @u AND used_at IS NULL',
        {'u': account.id, 'now': now});
    final salt = SessionService.randomToken(16);
    await ctx.db.query('''
      INSERT INTO password_resets (id, user_id, code_hash, salt, attempts, requested_at, expires_at, used_at)
      VALUES (@id, @u, @hash, @salt, 0, @now, @expires, NULL)''', {
      'id': SessionService.randomToken(12),
      'u': account.id,
      'hash': _hash(salt, code),
      'salt': salt,
      'now': now,
      'expires': now.add(codeTtl),
    });
    await mailer.send(
      userId: account.id,
      to: account.email,
      subject: 'Seu código do Coffee Shop',
      body: 'Seu código para criar uma senha nova é $code. Ele vale por 15 minutos e só uma vez. '
          'Se não foi você que pediu, ignore este e-mail.',
    );
  }

  Future<void> _insert(String userId, DateTime now) => ctx.db.query('''
      INSERT INTO password_resets (id, user_id, code_hash, salt, attempts, requested_at, expires_at, used_at)
      VALUES (@id, @u, '-', '-', 0, @now, @now, @now)''',
      {'id': SessionService.randomToken(12), 'u': userId, 'now': now});

  /// Troca a senha. `false` = código errado, vencido, usado ou esgotado (sempre a mesma resposta).
  Future<bool> reset({required String identifier, required String code, required String newPassword}) async {
    final account = await findAccount(identifier);
    // Mesmo sem conta, calcula um hash para o tempo ficar parecido.
    if (account == null || !account.canSetPassword) {
      _hash('x', code);
      return false;
    }
    final now = ctx.now().toUtc();
    final rows = await ctx.db.query('''
      SELECT id, code_hash, salt, attempts FROM password_resets
       WHERE user_id = @u AND used_at IS NULL AND expires_at > @now
       ORDER BY requested_at DESC LIMIT 1''', {'u': account.id, 'now': now});
    if (rows.isEmpty) return false;
    final r = rows.first;
    final id = r[0] as String;
    final attempts = r[3] as int;
    if (attempts >= maxAttempts) return false;
    if (!_constantTimeEquals(_hash(r[2] as String, code), r[1] as String)) {
      await ctx.db.query('''
        UPDATE password_resets SET attempts = attempts + 1,
               used_at = CASE WHEN attempts + 1 >= @max THEN @now ELSE used_at END
         WHERE id = @id''', {'id': id, 'max': maxAttempts, 'now': now});
      return false;
    }
    final hash = ctx.hasher.hash(newPassword);
    await ctx.db.query('UPDATE password_resets SET used_at = @now WHERE id = @id', {'id': id, 'now': now});
    await ctx.db.query('UPDATE users SET password_hash = @hash WHERE id = @u', {'hash': hash, 'u': account.id});
    await ctx.sessions.revokeAll(account.id);
    await RateLimiter(ctx).accountClear('user:${account.id}');
    return true;
  }

  static bool _constantTimeEquals(String a, String b) {
    final x = utf8.encode(a);
    final y = utf8.encode(b);
    var diff = x.length ^ y.length;
    for (var i = 0; i < y.length; i++) {
      diff |= (i < x.length ? x[i] : 0) ^ y[i];
    }
    return diff == 0;
  }
}
