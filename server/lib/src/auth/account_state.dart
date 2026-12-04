import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/responses.dart';

/// Situação da conta (030): em análise ou bloqueada. Conferida no login (depois das credenciais
/// certas) e em toda chamada com sessão. Bloqueado vence análise. Ao recusar, as sessões e os
/// aparelhos lembrados da conta são encerrados.
class AccountState {
  AccountState(this.ctx);
  final AppContext ctx;

  static const underReviewMessage = 'Seu perfil está em análise.';
  static const suspendedMessage = 'Seu perfil foi bloqueado.';

  /// `null` quando a conta está ativa; senão o `403` do contrato.
  Future<Response?> refuse(String userId, {bool revoke = true}) async {
    final r = await ctx.db.query('SELECT status, status_reason FROM users WHERE id = @id', {'id': userId});
    if (r.isEmpty) return null;
    final status = r.first[0] as String;
    if (status == 'active') return null;
    if (revoke) await _endSessions(userId);
    if (status == 'suspended') {
      return apiError(403, 'account_suspended', suspendedMessage,
          details: {'reason': (r.first[1] as String?) ?? 'Não informado'});
    }
    return apiError(403, 'account_under_review', underReviewMessage);
  }

  Future<void> _endSessions(String userId) async {
    final now = ctx.now().toUtc();
    await ctx.db.query('UPDATE sessions SET revoked_at = @now WHERE user_id = @u AND revoked_at IS NULL',
        {'u': userId, 'now': now});
    await ctx.db.query('DELETE FROM remembered_devices WHERE user_id = @u', {'u': userId});
  }

  /// Depois do `requireSession`: toda rota com sessão confere a situação.
  Middleware gate() => (inner) => (request) async {
        final userId = request.context['userId'] as String?;
        if (userId == null) return inner(request);
        return await refuse(userId) ?? inner(request);
      };
}
