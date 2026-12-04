import 'package:postgres/postgres.dart' show ServerException, Sql;
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../coupons/coupon_service.dart';
import '../http/responses.dart';
import '../legal/legal_service.dart';
import '../validation/validator.dart';
import 'email_confirmer.dart';
import 'password_recovery.dart';
import 'rate_limiter.dart';
import 'account_state.dart';
import 'remember_service.dart';
import 'session_service.dart';
import 'users.dart';

/// Contas e login (005): login por e-mail ou usuário, cadastro, Google/Apple, conta lembrada,
/// logout que esquece o aparelho, recuperação de senha e `GET /me`.
class AuthRoutes {
  AuthRoutes(this.ctx, {EmailConfirmer confirmer = const AutoApproveConfirmer()})
      : limiter = RateLimiter(ctx),
        remember = RememberService(ctx),
        legal = LegalService(ctx),
        recovery = PasswordRecovery(ctx),
        accountState = AccountState(ctx),
        _confirmer = confirmer;

  final AppContext ctx;
  final RateLimiter limiter;
  final RememberService remember;
  final LegalService legal;
  final PasswordRecovery recovery;
  final AccountState accountState;
  final EmailConfirmer _confirmer;

  static const invalidCredentialsMessage = 'Usuário ou senha incorretos.';

  // ----------------------------------------------------------------- login (US1)

  Future<Response> login(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final problems = Validator.login(body);
    if (problems.isNotEmpty) return validationError(problems);

    final raw = (body['identifier'] ?? body['email']) as String;
    final identifier = Validator.normalizeIdentifier(raw);
    final password = body['password'] as String;
    final ip = RateLimiter.ipOf(request);

    final ipLocked = await limiter.ipLockedSeconds(ip, 'login');
    if (ipLocked != null) return RateLimiter.tooManyAttempts(ipLocked);

    final column = identifier.contains('@') ? 'email' : 'lower(username)';
    final rows = await ctx.db.query('SELECT id, password_hash FROM users WHERE $column = @v', {'v': identifier});
    final userId = rows.isEmpty ? null : rows.first[0] as String;
    final hash = rows.isEmpty ? null : rows.first[1] as String?;
    // Chave do contador: a conta (e-mail e usuário somam juntos) ou o que foi digitado.
    final key = userId == null
        ? 'id:${identifier.length > 250 ? identifier.substring(0, 250) : identifier}'
        : 'user:$userId';

    final locked = await limiter.accountLockedSeconds(key);
    if (locked != null) return RateLimiter.accountLocked(locked);

    // Sempre roda o bcrypt: contra o hash real ou o falso (tempo igual). Conta só de Google/Apple
    // não tem senha: mesma resposta de senha errada.
    final ok = hash == null ? ctx.hasher.verifyDummy(password) : ctx.hasher.verify(password, hash);
    if (!ok) {
      final ipBlocked = await limiter.ipHit(ip, 'login');
      final lockedNow = await limiter.accountFailure(key);
      if (lockedNow) return RateLimiter.accountLocked(RateLimiter.lockDuration.inSeconds);
      if (ipBlocked) return RateLimiter.tooManyAttempts(RateLimiter.scopes['login']!.window.inSeconds);
      return apiError(401, 'invalid_credentials', invalidCredentialsMessage);
    }

    await limiter.accountClear(key);
    // 030: credenciais certas, conta em análise ou bloqueada.
    if (await accountState.refuse(userId!) case final refused?) return refused;
    return _signedIn(userId, loginHint: raw.trim(), rememberMode: body['remember'] as String?);
  }

  /// Sessão nova + lembrete do aparelho (cookie na web, corpo no celular). Conta de equipe (ADM,
  /// entregador) nunca é lembrada (024 FR-002a).
  Future<Response> _signedIn(
    String userId, {
    required String loginHint,
    String? rememberMode,
    int status = 200,
    Map<String, Object?> extra = const {},
  }) async {
    final session = await ctx.sessions.create(userId);
    final user = await userJson(ctx, userId);
    final staff = staffRoles.contains(user['role']);
    final token =
        staff ? null : await remember.create(userId: userId, sessionToken: session.token, loginHint: loginHint);
    final inBody = rememberMode == 'body';
    final body = {
      'token': session.token,
      'expiresAt': utc(session.expiresAt),
      'user': user,
      if (inBody && token != null) 'rememberToken': token,
      ...extra,
    };
    final headers = token == null
        ? const <String, String>{}
        : inBody
            ? const <String, String>{}
            : {'set-cookie': remember.setCookie(token)};
    return status == 201 ? jsonCreated(body, headers: headers) : jsonOk(body, headers: headers);
  }

  /// Papéis que entram só com senha (024 FR-002a; 028).
  static const staffRoles = {'adm', 'entregador'};

  static const staffPasswordOnlyMessage = 'Contas ADM entram só com senha.';

  Future<String?> _roleOf(String userId) async {
    final r = await ctx.db.query('SELECT role FROM users WHERE id = @id', {'id': userId});
    return r.isEmpty ? null : r.first[0] as String;
  }

  Response _staffPasswordOnly(String role, {bool codeSent = false}) => apiError(
        403,
        'staff_password_only',
        role == 'entregador' ? 'Contas de entregador entram só com senha.' : staffPasswordOnlyMessage,
        details: {'role': role, 'codeSent': codeSent},
      );

  // -------------------------------------------------------------- cadastro (US2)

  Future<Response> register(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final problems = Validator.register(body);
    if (problems.isNotEmpty) return validationError(problems);
    if (!await legal.matchesCurrent(body['acceptedTerms'] as Map)) return legal.outdated();

    final ip = RateLimiter.ipOf(request);
    final locked = await limiter.ipLockedSeconds(ip, 'register');
    if (locked != null) return RateLimiter.tooManyAttempts(locked);
    if (await limiter.ipHit(ip, 'register')) {
      return RateLimiter.tooManyAttempts(RateLimiter.scopes['register']!.window.inSeconds);
    }

    final name = (body['name'] as String).trim();
    final username = (body['username'] as String).trim().toLowerCase();
    final email = Validator.normalizeEmail(body['email'] as String);
    if ((await ctx.db.query('SELECT 1 FROM users WHERE email = @e', {'e': email})).isNotEmpty) {
      return apiError(409, 'email_taken', 'Este e-mail já tem conta. Entre ou recupere a senha.');
    }
    if ((await ctx.db.query('SELECT 1 FROM users WHERE lower(username) = @u', {'u': username})).isNotEmpty) {
      return apiError(409, 'username_taken', 'Este nome de usuário já está em uso. Escolha outro.');
    }

    final hash = ctx.hasher.hash(body['password'] as String); // fora da transação
    final id = 'u_${SessionService.randomToken(9).toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}';
    final now = ctx.now().toUtc();
    final versions = await legal.currentAcceptable();
    late String confirmation;
    try {
      await ctx.db.transaction((tx) async {
        await tx.execute(Sql.named('''
          INSERT INTO users (id, name, email, username, password_hash, role, member_since, provider)
          VALUES (@id, @name, @email, @username, @hash, 'cliente', @now, 'password')'''),
            parameters: {'id': id, 'name': name, 'email': email, 'username': username, 'hash': hash, 'now': now});
        await tx.execute(Sql.named('''
          INSERT INTO legal_acceptances (id, user_id, terms_version, privacy_version, accepted_at, origin)
          VALUES (@aid, @id, @t, @p, @now, 'register')'''),
            parameters: {'aid': SessionService.randomToken(12), 'id': id, 't': versions.terms, 'p': versions.privacy, 'now': now});
        confirmation = await _confirmer.confirm(tx, id, now);
        // 022-A (R8): cupom de boas-vindas na mesma transação da conta nova.
        await CouponService.welcome((sql, [p = const {}]) => tx.execute(Sql.named(sql), parameters: p), id, now);
      });
    } on ServerException catch (e) {
      // Corrida entre dois cadastros iguais: o índice único decide.
      if (e.code == '23505') {
        final field = (e.constraintName ?? '').contains('email') ? 'email' : 'username';
        return field == 'email'
            ? apiError(409, 'email_taken', 'Este e-mail já tem conta. Entre ou recupere a senha.')
            : apiError(409, 'username_taken', 'Este nome de usuário já está em uso. Escolha outro.');
      }
      rethrow;
    }
    return _signedIn(id,
        loginHint: email,
        rememberMode: body['remember'] as String?,
        status: 201,
        extra: {'emailConfirmation': confirmation});
  }

  // --------------------------------------------------------- Google/Apple (US3)

  Future<Response> external(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final problems = Validator.external(body);
    if (problems.isNotEmpty) return validationError(problems);

    final ip = RateLimiter.ipOf(request);
    final ipLocked = await limiter.ipLockedSeconds(ip, 'login');
    if (ipLocked != null) return RateLimiter.tooManyAttempts(ipLocked);

    final identity = await ctx.externalProvider.verify(body['provider'] as String, body['grant'] as String);
    if (identity == null) {
      await limiter.ipHit(ip, 'login');
      return apiError(401, 'invalid_grant', 'Não foi possível entrar com essa conta. Tente de novo.');
    }
    final rows = await ctx.db.query('SELECT user_id FROM external_identities WHERE provider = @p AND subject = @s',
        {'p': identity.provider, 's': identity.subject});
    String userId;
    if (rows.isNotEmpty) {
      userId = rows.first[0] as String;
    } else {
      // Primeira vez com esta identidade: cria a conta sem senha e sem aceite (a tela de aceite
      // aparece no primeiro acesso, 021-A US1 cenário 5).
      userId = 'u_${SessionService.randomToken(9).toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}';
      final now = ctx.now().toUtc();
      final base = identity.email.split('@').first.toLowerCase().replaceAll(RegExp(r'[^a-z0-9._]'), '');
      final username = '${base.isEmpty || !RegExp('^[a-z]').hasMatch(base) ? 'cliente' : base}'
          '${SessionService.randomToken(3).toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}';
      await ctx.db.transaction((tx) async {
        await tx.execute(Sql.named('''
          INSERT INTO users (id, name, email, username, password_hash, role, member_since, provider, email_confirmed_at)
          VALUES (@id, @name, @email, @username, NULL, 'cliente', @now, @provider, @now)'''), parameters: {
          'id': userId,
          'name': identity.name,
          'email': identity.email.toLowerCase(),
          'username': username.length > 20 ? username.substring(0, 20) : username,
          'now': now,
          'provider': identity.provider,
        });
        await tx.execute(Sql.named('''
          INSERT INTO external_identities (provider, subject, user_id, created_at) VALUES (@p, @s, @u, @now)'''),
            parameters: {'p': identity.provider, 's': identity.subject, 'u': userId, 'now': now});
        await CouponService.welcome((sql, [p = const {}]) => tx.execute(Sql.named(sql), parameters: p), userId, now);
      });
    }
    if (await accountState.refuse(userId) case final refused?) return refused; // 030
    // 024 FR-002a/b: conta de equipe não entra por Google/Apple. Sem senha, recebe o código da 005
    // para criar uma.
    final role = await _roleOf(userId);
    if (role != null && staffRoles.contains(role)) {
      final hasPassword = await ctx.db.query('SELECT password_hash IS NOT NULL FROM users WHERE id = @id', {'id': userId});
      final codeSent = hasPassword.first[0] != true;
      if (codeSent) await recovery.request(identity.email.toLowerCase());
      return _staffPasswordOnly(role, codeSent: codeSent);
    }
    return _signedIn(userId, loginHint: identity.email, rememberMode: body['remember'] as String?);
  }

  // ------------------------------------------------------- conta lembrada (US5)

  Future<Response> remembered(Request request) async {
    final parsed = jsonBody(request, allowEmpty: true);
    if (parsed.error != null) return parsed.error!;
    final problems = Validator.rememberToken(parsed.json!['rememberToken']);
    if (problems.isNotEmpty) return validationError(problems);
    final device = await remember.find(RememberService.tokenFrom(request, parsed.json));
    if (device == null) return _rememberedNotFound();
    final r = await ctx.db.query('SELECT name, avatar_id, provider, role FROM users WHERE id = @id', {'id': device.userId});
    final u = r.first.toColumnMap();
    if (await accountState.refuse(device.userId) case final refused?) return refused; // 030
    if (staffRoles.contains(u['role'])) return _staffPasswordOnly(u['role'] as String);
    return jsonOk({
      'name': u['name'],
      'avatarUrl': u['avatar_id'] == null ? null : '/v1/avatars/${u['avatar_id']}',
      'initials': initialsOf(u['name'] as String),
      'loginHint': device.loginHint,
      'provider': u['provider'],
      'sessionActive': await ctx.sessions.isActiveHash(device.sessionTokenHash),
    });
  }

  Future<Response> resume(Request request) async {
    final parsed = jsonBody(request, allowEmpty: true);
    if (parsed.error != null) return parsed.error!;
    final problems = Validator.rememberToken(parsed.json!['rememberToken']);
    if (problems.isNotEmpty) return validationError(problems);
    final fromBody = parsed.json!['rememberToken'] != null;
    final device = await remember.find(RememberService.tokenFrom(request, parsed.json));
    if (device == null) return _rememberedNotFound();
    if (await accountState.refuse(device.userId) case final refused?) return refused; // 030
    final role = await _roleOf(device.userId);
    if (role != null && staffRoles.contains(role)) return _staffPasswordOnly(role);
    if (!await ctx.sessions.isActiveHash(device.sessionTokenHash)) {
      return apiError(401, 'session_expired', 'Sua sessão terminou. Digite a senha para entrar.');
    }
    await ctx.sessions.revokeHash(device.sessionTokenHash);
    final session = await ctx.sessions.create(device.userId);
    final token = await remember.rotate(device, sessionToken: session.token);
    final body = {
      'token': session.token,
      'expiresAt': utc(session.expiresAt),
      'user': await userJson(ctx, device.userId),
      if (fromBody) 'rememberToken': token,
    };
    return jsonOk(body, headers: fromBody ? const {} : {'set-cookie': remember.setCookie(token)});
  }

  Response _rememberedNotFound() => Response(
        404,
        body: '{"error":{"code":"remembered_not_found","message":"Não encontramos uma conta lembrada neste aparelho."}}',
        headers: {'content-type': 'application/json; charset=utf-8', 'set-cookie': remember.clearCookie()},
      );

  /// Encerra a sessão e esquece o aparelho (FR-018): "Sair" e "Trocar de conta".
  Future<Response> logout(Request request) async {
    await remember.revokeForSession(request.token);
    await ctx.sessions.revoke(request.token);
    return Response(204, headers: {'set-cookie': remember.clearCookie()});
  }

  Future<Response> me(Request request) async => jsonOk(await userJson(ctx, request.userId));

  // -------------------------------------------------------- recuperação (US6)

  Future<Response> forgot(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final problems = Validator.forgot(body);
    if (problems.isNotEmpty) return validationError(problems);
    final ip = RateLimiter.ipOf(request);
    final locked = await limiter.ipLockedSeconds(ip, 'recovery');
    if (locked != null) return RateLimiter.tooManyAttempts(locked);
    if (await limiter.ipHit(ip, 'recovery')) {
      return RateLimiter.tooManyAttempts(RateLimiter.scopes['recovery']!.window.inSeconds);
    }
    await recovery.request(Validator.normalizeIdentifier(body['identifier'] as String));
    return Response(202,
        body: '{"message":"${PasswordRecovery.forgotMessage}"}',
        headers: {'content-type': 'application/json; charset=utf-8'});
  }

  Future<Response> resetPassword(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final problems = Validator.reset(body);
    if (problems.isNotEmpty) return validationError(problems);
    final ip = RateLimiter.ipOf(request);
    final locked = await limiter.ipLockedSeconds(ip, 'recovery');
    if (locked != null) return RateLimiter.tooManyAttempts(locked);
    final ok = await recovery.reset(
      identifier: Validator.normalizeIdentifier(body['identifier'] as String),
      code: body['code'] as String,
      newPassword: body['newPassword'] as String,
    );
    if (!ok) {
      if (await limiter.ipHit(ip, 'recovery')) {
        return RateLimiter.tooManyAttempts(RateLimiter.scopes['recovery']!.window.inSeconds);
      }
      return apiError(400, 'invalid_code', 'Código inválido ou vencido. Peça um novo.');
    }
    return noContent();
  }
}
