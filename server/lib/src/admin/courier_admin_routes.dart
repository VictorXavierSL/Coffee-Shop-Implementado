import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/responses.dart';
import '../validation/validator.dart';
import 'user_admin_routes.dart';

/// Entregadores (026 US6, FR-007a): lista separada pelo papel `entregador`, com os contadores da
/// 028. Até a 028 existir, os contadores ficam em 0 (nota cruzada do plano). As ações de suporte e
/// de papel usam as rotas de usuário.
class CourierAdminRoutes {
  CourierAdminRoutes(this.ctx, this.users);
  final AppContext ctx;
  final UserAdminRoutes users;

  static const emptyCounters = {'inProgress': 0, 'deliveredToday': 0, 'absent30d': 0};

  /// `GET /admin/couriers?q&status&cursor`.
  Future<Response> list(Request request) => users.list(request, onlyRole: 'entregador');

  /// `GET /admin/couriers/{id}`: a ficha do usuário com os contadores.
  Future<Response> get(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _notFound();
    final d = await users.detail((sql, [p = const {}]) => ctx.db.query(sql, p), id);
    if (d == null || d['role'] != 'entregador') return _notFound();
    return jsonOk({...d, 'counters': emptyCounters});
  }

  static Response _notFound() => apiError(404, 'user_not_found', 'Conta não encontrada.');
}
