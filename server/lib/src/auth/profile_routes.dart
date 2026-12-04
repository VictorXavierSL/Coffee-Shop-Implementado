import 'package:postgres/postgres.dart' show ServerException, Sql;
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../validation/validator.dart';
import 'email_confirmer.dart';
import 'rate_limiter.dart';
import 'session_service.dart';
import 'users.dart';

/// Perfil (010, contrato 1.5.0): editar nome e usuário, trocar e-mail e trocar (ou criar) a senha.
/// Toda consulta é parametrizada; os textos passam pelas mesmas regras do cadastro (005).
class ProfileRoutes {
  ProfileRoutes(this.ctx, {EmailConfirmer confirmer = const AutoApproveConfirmer()})
      : limiter = RateLimiter(ctx),
        _confirmer = confirmer;

  final AppContext ctx;
  final RateLimiter limiter;
  final EmailConfirmer _confirmer;

  static const usernameTaken = 'Este nome de usuário já está em uso. Escolha outro.';
  static const emailTaken = 'Este e-mail já está em uso.';

  /// Chave do limitador da senha atual errada (5 em 15 min por conta).
  static String _key(String userId) => 'pwd:$userId';

  /// `PATCH /me`.
  Future<Response> update(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final problems = Validator.profileUpdate(body);
    if (problems.isNotEmpty) return validationError(problems);
    final userId = request.userId;
    final name = (body['name'] as String?)?.trim();
    final username = (body['username'] as String?)?.trim().toLowerCase();
    if (username != null) {
      final taken = await ctx.db.query('SELECT 1 FROM users WHERE lower(username) = @u AND id <> @id',
          {'u': username, 'id': userId});
      if (taken.isNotEmpty) return apiError(409, 'username_taken', usernameTaken);
    }
    try {
      await ctx.db.query('''
        UPDATE users SET name = COALESCE(@name, name), username = COALESCE(@username, username)
         WHERE id = @id''', {'name': name, 'username': username, 'id': userId});
    } on ServerException catch (e) {
      if (e.code == '23505') return apiError(409, 'username_taken', usernameTaken);
      rethrow;
    }
    return jsonOk(await userJson(ctx, userId));
  }

  /// `PUT /me/email`.
  Future<Response> changeEmail(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final problems = Validator.emailChange(body);
    if (problems.isNotEmpty) return validationError(problems);
    final userId = request.userId;
    final check = await checkPassword(userId, body['password'], 'password');
    if (check != null) return check;
    final email = Validator.normalizeEmail(body['email'] as String);
    final taken = await ctx.db.query('SELECT 1 FROM users WHERE email = @e AND id <> @id', {'e': email, 'id': userId});
    if (taken.isNotEmpty) return apiError(409, 'email_taken', emailTaken);
    final now = ctx.now().toUtc();
    try {
      await ctx.db.transaction((tx) async {
        await tx.execute(Sql.named('UPDATE users SET email = @e, email_confirmed_at = NULL WHERE id = @id'),
            parameters: {'e': email, 'id': userId});
        await _confirmer.confirm(tx, userId, now); // simulado: confirma na hora (005)
      });
    } on ServerException catch (e) {
      if (e.code == '23505') return apiError(409, 'email_taken', emailTaken);
      rethrow;
    }
    return jsonOk(await userJson(ctx, userId));
  }

  /// `PUT /me/password`: encerra as outras sessões e os lembretes da conta; a atual continua.
  Future<Response> changePassword(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final problems = Validator.passwordChange(body);
    if (problems.isNotEmpty) return validationError(problems);
    final userId = request.userId;
    final check = await checkPassword(userId, body['currentPassword'], 'currentPassword');
    if (check != null) return check;
    final hash = ctx.hasher.hash(body['newPassword'] as String);
    final now = ctx.now().toUtc();
    final current = SessionService.hashToken(request.token);
    await ctx.db.transaction((tx) async {
      await tx.execute(Sql.named('UPDATE users SET password_hash = @h WHERE id = @id'),
          parameters: {'h': hash, 'id': userId});
      await tx.execute(Sql.named('''
        UPDATE sessions SET revoked_at = @now
         WHERE user_id = @id AND token_hash <> @current AND revoked_at IS NULL'''),
          parameters: {'now': now, 'id': userId, 'current': current});
      await tx.execute(Sql.named('''
        UPDATE remembered_devices SET revoked_at = @now
         WHERE user_id = @id AND revoked_at IS NULL
           AND (session_token_hash IS NULL OR session_token_hash <> @current)'''),
          parameters: {'now': now, 'id': userId, 'current': current});
    });
    return Response(204);
  }

  /// Confere a senha atual quando a conta tem senha. `null` = pode seguir.
  /// Confere a senha atual (também usada pela 021-B). `null` = ok ou conta sem senha local.
  Future<Response?> checkPassword(String userId, Object? given, String field) async {
    final r = await ctx.db.query('SELECT password_hash FROM users WHERE id = @id', {'id': userId});
    final hash = r.first[0] as String?;
    if (hash == null) return null; // conta Google/Apple sem senha local
    if (given is! String || given.isEmpty) return validationError([Validator.field(field, 'required')]);
    final locked = await limiter.accountLockedSeconds(_key(userId));
    if (locked != null) return RateLimiter.tooManyAttempts(locked);
    if (!ctx.hasher.verify(given, hash)) {
      await limiter.accountFailure(_key(userId));
      return validationError([Validator.field(field, 'invalid')]);
    }
    await limiter.accountClear(_key(userId));
    return null;
  }
}
