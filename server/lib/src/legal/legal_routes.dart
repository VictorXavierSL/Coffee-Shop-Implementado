import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../auth/users.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../validation/validator.dart';
import 'legal_service.dart';

/// Termos, Política e Créditos (021-A): leitura pública e aceite.
class LegalRoutes {
  LegalRoutes(this.ctx) : legal = LegalService(ctx);
  final AppContext ctx;
  final LegalService legal;

  /// `GET /legal` — as três versões vigentes.
  Future<Response> versions(Request request) async {
    final c = await legal.current();
    return jsonOk({
      for (final type in LegalService.types)
        type: {'version': c[type]?.version ?? '1.0', 'effectiveAt': utc(c[type]?.effectiveAt ?? DateTime.utc(2026, 12, 2))},
    });
  }

  /// `GET /legal/{type}` — o documento vigente (tipo fora da lista → 404).
  Future<Response> document(Request request, String type) async {
    if (!Validator.legalTypes.contains(type)) return apiError(404, 'not_found', 'Documento não encontrado.');
    final doc = await documentJson(type);
    return doc == null ? apiError(404, 'not_found', 'Documento não encontrado.') : jsonOk(doc);
  }

  Future<Map<String, Object?>?> documentJson(String type) async {
    final rows = await ctx.db.query('''
      SELECT type, version, title, body, effective_at, changes_summary FROM legal_documents
       WHERE type = @type AND effective_at <= @now ORDER BY effective_at DESC LIMIT 1''',
        {'type': type, 'now': ctx.now().toUtc()});
    if (rows.isEmpty) return null;
    final r = rows.first;
    // 017 R5: a taxa configurada no texto das políticas.
    var body = r[3] as String;
    if (body.contains('{{taxa}}')) {
      final s = await ctx.db.query("SELECT value FROM settings WHERE key = 'cancellation_fee_percent'");
      body = body.replaceAll('{{taxa}}', s.isEmpty ? '10' : s.first[0] as String);
    }
    return {
      'type': r[0],
      'version': r[1],
      'title': r[2],
      'body': body,
      'effectiveAt': utc(r[4] as DateTime),
      'changesSummary': r[5],
    };
  }

  /// `POST /me/legal-acceptance` — primeiro acesso por Google/Apple ou versão nova.
  Future<Response> accept(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final body = parsed.json!;
    final problems = [
      ...Validator.acceptedTerms(body, 'body'),
      for (final key in body.keys)
        if (key != 'termsVersion' && key != 'privacyVersion') Validator.field(key, 'unknown'),
    ].map((p) => {...p, 'field': p['field']!.replaceFirst('body.', '')}).toList();
    if (problems.isNotEmpty) return validationError(problems);
    if (!await legal.matchesCurrent(body)) return legal.outdated();

    final already = await ctx.db.query('''
      SELECT 1 FROM legal_acceptances WHERE user_id = @u LIMIT 1''', {'u': request.userId});
    final provider = (await ctx.db.query('SELECT provider FROM users WHERE id = @u', {'u': request.userId})).first[0];
    final origin = already.isEmpty && provider != 'password' ? provider as String : 'new_version';
    if (!await legal.hasAccepted(request.userId)) {
      await legal.recordAcceptance(request.userId, origin, await legal.currentAcceptable());
    }
    return jsonOk(await userJson(ctx, request.userId));
  }
}
