import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../auth/session_service.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../validation/validator.dart';

/// Inter telas forçadas pelo ADM (024, decisão do dono de 2026-12-04): o ADM envia uma inter tela
/// de erro da 004 e ela aparece **em todas as contas de cliente e entregador**, nunca na de quem
/// é ADM. Cada conta recebe cada envio uma vez, em até [lifetime], junto do contador de
/// notificações (`GET /me/notifications/unread-count`, campo `demoInterScreen`).
class DemoInterScreens {
  DemoInterScreens(this.ctx);
  final AppContext ctx;

  static const screens = {
    'no_internet',
    'server_down',
    'unexpected_error',
    'product_unavailable',
    'order_not_found',
    'not_found',
  };

  static const lifetime = Duration(minutes: 2);

  /// `POST /demo/inter-screens` `{ "screen": "<código>" }` (ADM e `DEMO_MODE`, conferidos e
  /// auditados pelo `demoGuard`).
  Future<Response> force(Request request) async {
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final screen = parsed.json?['screen'];
    if (screen is! String || !screens.contains(screen)) {
      return validationError([Validator.field('screen', 'invalid')]);
    }
    final now = ctx.now().toUtc();
    final id = 'dis_${SessionService.randomToken(12).toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}';
    final expires = now.add(lifetime);
    await ctx.db.query('''
      INSERT INTO demo_inter_screens (id, screen, created_by, created_at, expires_at)
      VALUES (@id, @screen, @by, @now, @expires)''',
        {'id': id, 'screen': screen, 'by': request.userId, 'now': now, 'expires': expires});
    return jsonCreated({'id': id, 'screen': screen, 'expiresAt': utc(expires)});
  }

  /// O envio mais recente ainda não visto por [userId] (nunca para ADM), já marcado como visto.
  Future<Map<String, Object>?> takeFor(String userId) async {
    final role = await ctx.db.query('SELECT role FROM users WHERE id = @id', {'id': userId});
    if (role.isEmpty || role.first[0] == 'adm') return null;
    final now = ctx.now().toUtc();
    final r = await ctx.db.query('''
      SELECT d.id, d.screen FROM demo_inter_screens d
       WHERE d.expires_at > @now
         AND NOT EXISTS (SELECT 1 FROM demo_inter_screen_seen s WHERE s.screen_id = d.id AND s.user_id = @user)
       ORDER BY d.created_at DESC LIMIT 1''', {'now': now, 'user': userId});
    if (r.isEmpty) return null;
    final id = r.first[0]! as String;
    // Marca todos os pendentes: só o mais recente aparece.
    await ctx.db.query('''
      INSERT INTO demo_inter_screen_seen (screen_id, user_id, seen_at)
      SELECT d.id, @user, @now FROM demo_inter_screens d WHERE d.expires_at > @now
      ON CONFLICT DO NOTHING''', {'user': userId, 'now': now});
    return {'id': id, 'screen': r.first[1]! as String};
  }
}
