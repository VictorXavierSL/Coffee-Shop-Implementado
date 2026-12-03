import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../validation/validator.dart';

/// `POST /auth/login`, `POST /auth/logout`, `GET /me`.
class AuthRoutes {
  AuthRoutes(this.ctx);
  final AppContext ctx;

  static const maxFailedLogins = 5;
  static const lockDuration = Duration(minutes: 15);

  Future<Response> login(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final problems = Validator.login(body);
    if (problems.isNotEmpty) return validationError(problems);

    final email = Validator.normalizeEmail(body['email'] as String);
    final password = body['password'] as String;
    final now = ctx.now().toUtc();

    final locked = await _lockedSeconds(email, now);
    if (locked != null) return _locked(locked);

    final rows = await ctx.db.query('SELECT id, password_hash FROM users WHERE email = @email', {'email': email});
    // Sempre roda o bcrypt: contra o hash real ou contra o hash falso (tempo igual — R11 L2).
    final ok = rows.isEmpty
        ? ctx.hasher.verifyDummy(password)
        : ctx.hasher.verify(password, rows.first[1] as String);

    if (!ok) {
      final lockedNow = await _registerFailure(email, now);
      if (lockedNow) return _locked(lockDuration.inSeconds);
      return apiError(401, 'invalid_credentials', 'E-mail ou senha incorretos.');
    }

    await ctx.db.query('DELETE FROM login_attempts WHERE identifier = @id', {'id': email});
    final userId = rows.first[0] as String;
    final session = await ctx.sessions.create(userId);
    return jsonOk({
      'token': session.token,
      'expiresAt': utc(session.expiresAt),
      'user': await userJson(userId),
    });
  }

  Future<Response> logout(Request request) async {
    await ctx.sessions.revoke(request.token);
    return noContent();
  }

  Future<Response> me(Request request) async => jsonOk(await userJson(request.userId));

  /// Dados públicos do usuário (sem hash de senha).
  Future<Map<String, Object?>> userJson(String id) async {
    final r = await ctx.db.query('''
      SELECT id, name, email, username, role, avatar_url, member_since, address_title, address_line
        FROM users WHERE id = @id''', {'id': id});
    final u = r.first.toColumnMap();
    return {
      'id': u['id'],
      'name': u['name'],
      'email': u['email'],
      'username': u['username'],
      'role': u['role'],
      'avatarUrl': u['avatar_url'],
      'memberSince': utc(u['member_since'] as DateTime),
      'address': u['address_title'] == null ? null : {'title': u['address_title'], 'line': u['address_line']},
    };
  }

  Future<int?> _lockedSeconds(String email, DateTime now) async {
    final r = await ctx.db.query('SELECT locked_until FROM login_attempts WHERE identifier = @id', {'id': email});
    if (r.isEmpty) return null;
    final until = r.first[0] as DateTime?;
    if (until == null) return null;
    final left = until.toUtc().difference(now);
    if (left <= Duration.zero) {
      // Fim do bloqueio zera o contador.
      await ctx.db.query('DELETE FROM login_attempts WHERE identifier = @id AND locked_until <= @now',
          {'id': email, 'now': now});
      return null;
    }
    return (left.inMilliseconds / 1000).ceil();
  }

  /// Conta a falha de forma atômica (UPSERT); devolve `true` se esta falha bloqueou.
  /// Logins errados simultâneos contam certo e bloqueiam uma vez só.
  Future<bool> _registerFailure(String email, DateTime now) async {
    final r = await ctx.db.query('''
      INSERT INTO login_attempts AS a (identifier, failed_attempts, locked_until, updated_at)
      VALUES (@id, 1, NULL, @now)
      ON CONFLICT (identifier) DO UPDATE
         SET failed_attempts = a.failed_attempts + 1,
             locked_until = CASE WHEN a.failed_attempts + 1 >= @max THEN @until ELSE a.locked_until END,
             updated_at = @now
      RETURNING failed_attempts''', {'id': email, 'now': now, 'max': maxFailedLogins, 'until': now.add(lockDuration)});
    // A partir da 5ª falha (inclusive as simultâneas que chegaram juntas): bloqueado, mesmo 429.
    return (r.first[0] as int) >= maxFailedLogins;
  }

  Response _locked(int seconds) {
    final minutes = (seconds / 60).ceil();
    return apiError(
      429,
      'account_locked',
      'Muitas tentativas. Tente novamente em $minutes ${minutes == 1 ? 'minuto' : 'minutos'}.',
      details: {'retryAfterSeconds': seconds},
    );
  }
}

