import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../legal/legal_routes.dart';
import '../seed/seed_base.dart';
import '../admin/audit_log.dart';
import '../validation/validator.dart';

/// Rotas de demonstração (simuladas, `docs/SIMULACOES.md`): `POST /demo/reset`,
/// `GET /demo/inbox` (005) e `POST /demo/legal/{type}/publish` (021-A). O avanço de pedido fica
/// em `OrderRoutes.advance`. Modo desligado → `403 demo_disabled`.
class DemoRoutes {
  DemoRoutes(this.ctx, this.seed);
  final AppContext ctx;
  final SeedBase seed;

  bool _keyOk(Request request) {
    final expected = ctx.config.demoResetKey;
    final given = request.headers['x-demo-key'];
    return ctx.config.demoMode && expected.isNotEmpty && given != null && constantTimeEquals(given, expected);
  }

  /// ADM pela sessão (aba Demonstração, 024 FR-013): o id da conta, ou `null`.
  Future<String?> _admin(Request request) async {
    if (!ctx.config.demoMode) return null;
    final header = request.headers['authorization'] ?? '';
    if (!header.startsWith('Bearer ') || header.length > 200) return null;
    final userId = await ctx.sessions.resolve(header.substring(7).trim());
    if (userId == null) return null;
    final r = await ctx.db.query('SELECT role FROM users WHERE id = @id', {'id': userId});
    return r.isNotEmpty && r.first[0] == 'adm' ? userId : null;
  }

  /// Só com `DEMO_MODE=true` e, além disso, `X-Demo-Key` igual ao `DEMO_RESET_KEY` (não vazio) ou
  /// uma sessão de ADM (024). O reset do ADM entra no registro (a conta `admin` volta com o seed).
  Future<Response> reset(Request request) async {
    final byKey = _keyOk(request);
    final adminId = byKey ? null : await _admin(request);
    if (!byKey && adminId == null) {
      ctx.log('${utc(DateTime.now())} reset de demonstração recusado');
      return demoDisabled();
    }
    final took = await seed.reset();
    await ctx.db.cleanup(ctx.now());
    ctx.log('${utc(DateTime.now())} banco restaurado ao seed em ${took.inMilliseconds} ms');
    if (adminId != null) {
      await AuditLog.record(ctx.db.query, adminId: adminId, action: 'demo.reset', targetType: 'system', now: ctx.now());
    }
    return noContent();
  }

  /// `GET /demo/inbox?to=` — últimas 5 mensagens da conta (e-mail ou usuário). Só `DEMO_MODE`.
  Future<Response> inbox(Request request) async {
    if (!ctx.config.demoMode) return demoDisabled();
    final to = request.url.queryParameters['to'];
    final problems = Validator.identifierField(to, 'to');
    if (problems.isNotEmpty) return validationError(problems);
    final identifier = Validator.normalizeIdentifier(to!);
    final column = identifier.contains('@') ? 'u.email' : 'lower(u.username)';
    final rows = await ctx.db.query('''
      SELECT m.subject, m.body, m.created_at FROM demo_inbox m JOIN users u ON u.id = m.user_id
       WHERE $column = @v ORDER BY m.created_at DESC LIMIT 5''', {'v': identifier});
    return jsonOk({
      'messages': [
        for (final r in rows) {'subject': r[0], 'body': r[1], 'createdAt': utc(r[2] as DateTime)},
      ],
    });
  }

  /// `POST /demo/legal/{type}/publish` — versão + 0.1, vigente agora, com o resumo das mudanças.
  Future<Response> publishLegal(Request request, String type) async {
    final adminId = _keyOk(request) ? null : await _admin(request);
    if (!_keyOk(request) && adminId == null) return demoDisabled();
    if (!Validator.legalTypes.contains(type)) return apiError(404, 'not_found', 'Documento não encontrado.');
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final problems = Validator.changesSummary(parsed.json!);
    if (problems.isNotEmpty) return validationError(problems);

    final legal = LegalRoutes(ctx);
    final current = await legal.documentJson(type);
    final parts = ((current?['version'] as String?) ?? '1.0').split('.');
    var major = int.parse(parts[0]);
    var minor = int.parse(parts[1]) + 1;
    if (minor > 999) {
      major++;
      minor = 0;
    }
    final now = ctx.now().toUtc();
    await ctx.db.query('''
      INSERT INTO legal_documents (type, version, title, body, changes_summary, effective_at)
      VALUES (@type, @version, @title, @body, @summary, @now)''', {
      'type': type,
      'version': '$major.$minor',
      'title': current?['title'] ?? type,
      'body': current?['body'] ?? '',
      'summary': (parsed.json!['changesSummary'] as String).trim(),
      'now': now,
    });
    ctx.log('${now.toIso8601String()} versão $major.$minor de $type publicada (demonstração)');
    if (adminId != null) {
      await AuditLog.record(ctx.db.query,
          adminId: adminId, action: 'demo.legal_publish', targetType: 'legal', targetId: type, after: {'version': '$major.$minor'}, now: now);
    }
    return jsonOk((await legal.documentJson(type))!);
  }

  static bool constantTimeEquals(String a, String b) {
    final x = utf8.encode(a);
    final y = utf8.encode(b);
    var diff = x.length ^ y.length;
    for (var i = 0; i < y.length; i++) {
      diff |= (i < x.length ? x[i] : 0) ^ y[i];
    }
    return diff == 0;
  }
}
