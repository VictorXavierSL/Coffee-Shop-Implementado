import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../auth/session_service.dart';
import '../http/responses.dart';

/// Versões vigentes e aceites dos Termos e da Política (021-A research R2).
///
/// A versão vigente de cada tipo é a de maior `effective_at` que já começou a valer.
class LegalService {
  LegalService(this.ctx);
  final AppContext ctx;

  static const types = ['terms', 'privacy', 'credits'];

  /// `{type: (version, effectiveAt)}` das versões vigentes.
  Future<Map<String, ({String version, DateTime effectiveAt})>> current() async {
    final rows = await ctx.db.query('''
      SELECT DISTINCT ON (type) type, version, effective_at
        FROM legal_documents
       WHERE effective_at <= @now
       ORDER BY type, effective_at DESC''', {'now': ctx.now().toUtc()});
    return {
      for (final r in rows) r[0] as String: (version: r[1] as String, effectiveAt: (r[2] as DateTime).toUtc()),
    };
  }

  Future<({String terms, String privacy})> currentAcceptable() async {
    final c = await current();
    return (terms: c['terms']?.version ?? '1.0', privacy: c['privacy']?.version ?? '1.0');
  }

  /// A conta aceitou as versões vigentes dos Termos e da Política?
  Future<bool> hasAccepted(String userId) async {
    final v = await currentAcceptable();
    final rows = await ctx.db.query('''
      SELECT 1 FROM legal_acceptances
       WHERE user_id = @u AND terms_version = @t AND privacy_version = @p LIMIT 1''',
        {'u': userId, 't': v.terms, 'p': v.privacy});
    return rows.isNotEmpty;
  }

  Future<void> recordAcceptance(String userId, String origin, ({String terms, String privacy}) v) => ctx.db.query('''
      INSERT INTO legal_acceptances (id, user_id, terms_version, privacy_version, accepted_at, origin)
      VALUES (@id, @u, @t, @p, @now, @origin)''', {
        'id': SessionService.randomToken(12),
        'u': userId,
        't': v.terms,
        'p': v.privacy,
        'now': ctx.now().toUtc(),
        'origin': origin,
      });

  /// As versões enviadas são as vigentes? (o formato já foi conferido pelo validador)
  Future<bool> matchesCurrent(Map accepted) async {
    final v = await currentAcceptable();
    return accepted['termsVersion'] == v.terms && accepted['privacyVersion'] == v.privacy;
  }

  Future<Map<String, Object?>> currentDetails() async {
    final v = await currentAcceptable();
    return {'termsVersion': v.terms, 'privacyVersion': v.privacy};
  }

  /// `409 terms_outdated` com as versões vigentes.
  Future<Response> outdated() async => apiError(
        409,
        'terms_outdated',
        'Os termos foram atualizados. Leia a versão nova e aceite para continuar.',
        details: await currentDetails(),
      );
}
