import 'package:postgres/postgres.dart' show Sql, TxSession;
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../auth/password_recovery.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../orders/order_routes.dart' show QueryFn;
import '../orders/order_status.dart';
import '../validation/validator.dart';
import 'admin_guard.dart';
import 'admin_text.dart';
import 'audit_log.dart';

/// Pessoas pelo Painel de ADM (026 US1–US4, contrato 1.6.0): lista com busca e filtros, ficha só
/// com os dados de suporte (LGPD), recuperação de senha, desbloquear tentativas, suspender e
/// reativar, papéis e a análise da 030 (T007). Ações sensíveis pedem a senha a cada vez (024 A-1).
class UserAdminRoutes {
  UserAdminRoutes(this.ctx, this.guard) : recovery = PasswordRecovery(ctx);
  final AppContext ctx;
  final AdminGuard guard;
  final PasswordRecovery recovery;

  static const pageSize = 20;
  static const statuses = {'active', 'suspended', 'under_review', 'locked'};
  static const roles = {'cliente', 'adm', 'entregador'};

  QueryFn get _q => (sql, [params = const {}]) => ctx.db.query(sql, params);
  static QueryFn _txq(TxSession tx) => (sql, [params = const {}]) => tx.execute(Sql.named(sql), parameters: params);

  /// Curingas da busca viram texto comum (R5).
  static String likePattern(String q) =>
      '%${q.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_')}%';

  static const _lockedSql = '''
      EXISTS (SELECT 1 FROM login_attempts la WHERE la.identifier = 'user:' || u.id AND la.locked_until > @now)''';

  /// Lista (US1). [onlyRole] fixa o papel (lista de entregadores, US6).
  Future<Response> list(Request request, {String? onlyRole}) async {
    final p = request.url.queryParameters;
    final raw = (p['q'] ?? '').trim();
    final status = p['status'];
    final role = onlyRole ?? p['role'];
    final offset = int.tryParse(p['cursor'] ?? '0') ?? -1;
    final problems = [
      if (raw.length > 80) Validator.field('q', 'length'),
      // 009 T008: o caractere nulo derrubava a consulta no Postgres (500); controle vira 400.
      if (Validator.hasControl(raw)) Validator.field('q', 'format'),
      if (status != null && !statuses.contains(status)) Validator.field('status', 'enum'),
      if (role != null && !roles.contains(role)) Validator.field('role', 'enum'),
      if (offset < 0) Validator.field('cursor', 'format'),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    final rows = await ctx.db.query('''
      SELECT u.id, u.name, u.username, u.email, u.role, u.status, $_lockedSql AS locked
        FROM users u
       WHERE (CAST(@q AS TEXT) IS NULL OR u.name ILIKE @q ESCAPE '\\' OR u.username ILIKE @q ESCAPE '\\'
              OR u.email ILIKE @q ESCAPE '\\')
         AND (CAST(@role AS TEXT) IS NULL OR u.role = @role)
         AND (CAST(@status AS TEXT) IS NULL
              OR (@status = 'locked' AND $_lockedSql)
              OR (@status <> 'locked' AND u.status = @status))
       ORDER BY lower(u.name), u.id
       LIMIT ${pageSize + 1} OFFSET @offset''', {
      'q': raw.isEmpty ? null : likePattern(raw),
      'role': role,
      'status': status,
      'offset': offset,
      'now': ctx.now().toUtc(),
    });
    final items = [
      for (final r in rows.take(pageSize))
        {
          'id': r[0],
          'name': r[1],
          'username': r[2],
          'email': r[3],
          'role': r[4],
          'status': r[5],
          'locked': r[6],
        },
    ];
    return jsonOk({'items': items, 'nextCursor': rows.length > pageSize ? '${offset + pageSize}' : null});
  }

  /// Ficha mínima (FR-002): nunca senha, hash, token, cartão nem endereço completo.
  Future<Map<String, Object?>?> detail(QueryFn q, String id) async {
    final r = await q('''
      SELECT u.id, u.name, u.username, u.email, u.provider, u.member_since, u.last_login_at, u.status,
             u.status_reason, (SELECT s.username FROM users s WHERE s.id = u.status_by), u.status_at, u.review_note,
             u.role, (SELECT count(*)::int FROM orders o WHERE o.user_id = u.id), u.password_hash IS NOT NULL,
             $_lockedSql
        FROM users u WHERE u.id = @id''', {'id': id, 'now': ctx.now().toUtc()});
    if (r.isEmpty) return null;
    final u = r.first;
    final history = await q('''
      SELECT action, admin_username, created_at FROM audit_log
       WHERE target_type = 'user' AND target_id = @id ORDER BY created_at DESC LIMIT 20''', {'id': id});
    String? utc(Object? v) => v == null ? null : (v as DateTime).toUtc().toIso8601String();
    return {
      'id': u[0],
      'name': u[1],
      'username': u[2],
      'email': u[3],
      'provider': u[4],
      'createdAt': utc(u[5]),
      'lastLoginAt': utc(u[6]),
      'status': u[7],
      'statusReason': u[8],
      'statusBy': u[9],
      'statusAt': utc(u[10]),
      'reviewNote': u[11],
      'role': u[12],
      'orders': u[13],
      'hasPassword': u[14],
      'locked': u[15],
      'history': [
        for (final h in history) {'action': h[0], 'adminUsername': h[1], 'createdAt': utc(h[2])},
      ],
    };
  }

  Future<Response> get(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _notFound();
    final d = await detail(_q, id);
    return d == null ? _notFound() : jsonOk(d);
  }

  /// `POST /admin/users/{id}/password-reset` — o código vai pela caixa da 005; nunca na resposta.
  Future<Response> passwordReset(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _notFound();
    final r = await ctx.db.query('SELECT email, password_hash IS NOT NULL, role FROM users WHERE id = @id', {'id': id});
    if (r.isEmpty) return _notFound();
    final hasPassword = r.first[1] as bool;
    if (!hasPassword && r.first[2] == 'cliente') {
      return apiError(409, 'no_password', 'Esta conta entra pelo Google ou pela Apple e não tem senha.');
    }
    await recovery.request(r.first[0] as String);
    await AuditLog.record(_q,
        adminId: request.userId, action: 'user.password_reset', targetType: 'user', targetId: id, now: ctx.now());
    return Response(202);
  }

  /// `POST /admin/users/{id}/unlock` — zera o bloqueio por tentativas da 005.
  Future<Response> unlock(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _notFound();
    final r = await ctx.db.query('SELECT 1 FROM users WHERE id = @id', {'id': id});
    if (r.isEmpty) return _notFound();
    await ctx.db.query('DELETE FROM login_attempts WHERE identifier = @key', {'key': 'user:$id'});
    await AuditLog.record(_q, adminId: request.userId, action: 'user.unlock', targetType: 'user', targetId: id, now: ctx.now());
    return noContent();
  }

  Future<bool> _inProgress(QueryFn q, String id) async {
    final done = [...OrderStatusMachine.closed, 'not_paid'];
    final r = await q('SELECT count(*)::int FROM orders WHERE user_id = @u AND NOT (status = ANY(@done))', {'u': id, 'done': done});
    return (r.first[0] as int) > 0;
  }

  static Future<void> _endSessions(QueryFn q, String id, DateTime now) async {
    await q('UPDATE sessions SET revoked_at = @now WHERE user_id = @u AND revoked_at IS NULL', {'u': id, 'now': now});
    await q('DELETE FROM remembered_devices WHERE user_id = @u', {'u': id});
  }

  /// Muda a situação numa transação: confere, grava, encerra as sessões e registra.
  Future<Response> _changeStatus(
    Request request,
    String id, {
    required String action,
    required Future<Response?> Function(QueryFn q, Map<String, Object?> before) check,
    required String status,
    String? reason,
    String? note,
  }) async {
    if (Validator.pathId(id).isNotEmpty) return _notFound();
    final denied = await guard.reauth(request);
    if (denied != null) return denied;
    final now = ctx.now().toUtc();
    final outcome = await ctx.db.transaction<Object>((tx) async {
      final q = _txq(tx);
      final lock = await q('SELECT 1 FROM users WHERE id = @id FOR UPDATE', {'id': id});
      if (lock.isEmpty) return _notFound();
      final before = (await detail(q, id))!;
      final refused = await check(q, before);
      if (refused != null) return refused;
      await q('''
        UPDATE users SET status = @status, status_reason = @reason, status_by = @admin, status_at = @now,
               review_note = CASE WHEN @status = 'under_review' THEN @note ELSE review_note END
         WHERE id = @id''', {'id': id, 'status': status, 'reason': reason, 'admin': request.userId, 'now': now, 'note': note});
      if (status != 'active') await _endSessions(q, id, now);
      final after = (await detail(q, id))!;
      await AuditLog.record(q,
          adminId: request.userId,
          action: action,
          targetType: 'user',
          targetId: id,
          before: {'status': before['status'], 'statusReason': before['statusReason']},
          after: {'status': after['status'], 'statusReason': after['statusReason']},
          now: now);
      return after;
    });
    return outcome is Response ? outcome : jsonOk(outcome as Map<String, Object?>);
  }

  /// `POST /admin/users/{id}/suspend` ★ `{ reason }` (FR-004).
  Future<Response> suspend(Request request, String id) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final reason = parsed.json!['reason'];
    final problems = AdminText.check(reason, 'reason', 1, 250, required: true);
    if (problems.isNotEmpty) return validationError(problems);
    return _changeStatus(request, id, action: 'user.suspend', status: 'suspended', reason: AdminText.clean(reason as String),
        check: (q, before) async {
      if (before['role'] == 'adm') return apiError(409, 'target_is_admin', 'Contas de administrador não podem ser suspensas.');
      if (await _inProgress(q, id)) {
        return apiError(409, 'order_in_progress', 'A conta tem um pedido em andamento. Espere o pedido terminar.');
      }
      return null;
    });
  }

  /// `POST /admin/users/{id}/reactivate` ★.
  Future<Response> reactivate(Request request, String id) => _changeStatus(request, id,
      action: 'user.reactivate',
      status: 'active',
      check: (q, before) async => before['status'] == 'suspended'
          ? null
          : apiError(409, 'not_suspended', 'Esta conta não está suspensa.'));

  /// `POST /admin/users/{id}/review` ★ `{ note? }` (030 T007): coloca em análise.
  Future<Response> startReview(Request request, String id) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final note = parsed.json!['note'];
    final problems = note == null || (note is String && note.trim().isEmpty)
        ? const <Map<String, String>>[]
        : AdminText.check(note, 'note', 1, 500, required: false);
    if (problems.isNotEmpty) return validationError(problems);
    final clean = note is String && note.trim().isNotEmpty ? AdminText.clean(note) : null;
    return _changeStatus(request, id, action: 'user.review', status: 'under_review', note: clean, check: (q, before) async {
      if (before['role'] == 'adm') return apiError(409, 'target_is_admin', 'Contas de administrador não entram em análise.');
      if (before['status'] == 'suspended') return apiError(409, 'account_suspended', 'Reative a conta antes de colocá-la em análise.');
      return null;
    });
  }

  /// `POST /admin/users/{id}/review/end` ★ (030 T007): encerra a análise.
  Future<Response> endReview(Request request, String id) => _changeStatus(request, id,
      action: 'user.review_end',
      status: 'active',
      check: (q, before) async => before['status'] == 'under_review'
          ? null
          : apiError(409, 'not_under_review', 'Esta conta não está em análise.'));

  /// `PUT /admin/users/{id}/role` ★ `{ role }` (FR-006, FR-007a): sempre ao menos um ADM ativo;
  /// encerra as sessões da conta; conta sem senha recebe o código da 005 (`codeSent`).
  Future<Response> setRole(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _notFound();
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final role = parsed.json!['role'];
    if (role is! String || !roles.contains(role)) return validationError([Validator.field('role', 'enum')]);
    final denied = await guard.reauth(request);
    if (denied != null) return denied;
    final now = ctx.now().toUtc();
    final outcome = await ctx.db.transaction<Object>((tx) async {
      final q = _txq(tx);
      final lock = await q('SELECT 1 FROM users WHERE id = @id FOR UPDATE', {'id': id});
      if (lock.isEmpty) return _notFound();
      final before = (await detail(q, id))!;
      if (before['role'] == role) return before;
      if (before['role'] == 'adm') {
        final admins = await q("SELECT count(*)::int FROM users WHERE role = 'adm' AND status = 'active'");
        if ((admins.first[0] as int) <= 1) {
          return apiError(409, 'last_admin', 'É preciso manter ao menos uma conta de administrador ativa.');
        }
      }
      if (role != 'cliente' && await _inProgress(q, id)) {
        return apiError(409, 'order_in_progress', 'A conta tem um pedido em andamento. Espere o pedido terminar.');
      }
      await q('UPDATE users SET role = @role WHERE id = @id', {'id': id, 'role': role});
      await _endSessions(q, id, now);
      final after = (await detail(q, id))!;
      await AuditLog.record(q,
          adminId: request.userId,
          action: 'user.role',
          targetType: 'user',
          targetId: id,
          before: {'role': before['role']},
          after: {'role': role},
          now: now);
      return after;
    });
    if (outcome is Response) return outcome;
    final after = outcome as Map<String, Object?>;
    // 024 FR-002b: conta de equipe sem senha recebe o código para criar a sua.
    final codeSent = after['role'] != 'cliente' && after['hasPassword'] == false;
    if (codeSent) await recovery.request(after['email'] as String);
    return jsonOk({...after, 'codeSent': codeSent});
  }

  static Response _notFound() => apiError(404, 'user_not_found', 'Conta não encontrada.');
}
