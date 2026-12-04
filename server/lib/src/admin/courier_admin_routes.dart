import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/responses.dart';
import '../validation/validator.dart';
import 'admin_routes.dart';
import 'user_admin_routes.dart';

/// Entregadores (026 US6, FR-007a): lista separada pelo papel `entregador`, com os contadores da
/// 028 (em andamento, concluídas hoje, "Cliente ausente" em 30 dias). As ações de suporte e
/// de papel usam as rotas de usuário.
class CourierAdminRoutes {
  CourierAdminRoutes(this.ctx, this.users);
  final AppContext ctx;
  final UserAdminRoutes users;


  /// `GET /admin/couriers?q&status&cursor`.
  Future<Response> list(Request request) => users.list(request, onlyRole: 'entregador');

  /// `GET /admin/couriers/{id}`: a ficha do usuário com os contadores.
  Future<Response> get(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _notFound();
    final d = await users.detail((sql, [p = const {}]) => ctx.db.query(sql, p), id);
    if (d == null || d['role'] != 'entregador') return _notFound();
    return jsonOk({...d, 'counters': await counters(id)});
  }

  /// Contadores da 028: em andamento, concluídas hoje (fuso de Palmas) e "Cliente ausente" em 30 dias.
  Future<Map<String, int>> counters(String courierId) async {
    final now = ctx.now().toUtc();
    final day = AdminRoutes.dayOf(now);
    final r = await ctx.db.query('''
      SELECT
        (SELECT count(*)::int FROM orders WHERE courier_id = @c AND status IN ('awaiting_courier', 'on_the_way', 'at_door')),
        (SELECT count(*)::int FROM orders WHERE courier_id = @c AND status IN ('delivered', 'completed')
            AND COALESCE(courier_marked_at, closed_at) >= @from AND COALESCE(courier_marked_at, closed_at) < @to),
        (SELECT count(*)::int FROM delivery_marks WHERE courier_id = @c AND kind = 'absent' AND received_at >= @since)''',
        {'c': courierId, 'from': day.from, 'to': day.to, 'since': now.subtract(const Duration(days: 30))});
    return {'inProgress': r.first[0] as int, 'deliveredToday': r.first[1] as int, 'absent30d': r.first[2] as int};
  }

  static Response _notFound() => apiError(404, 'user_not_found', 'Conta não encontrada.');
}
