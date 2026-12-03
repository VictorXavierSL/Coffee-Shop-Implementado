import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../config.dart';
import '../http/responses.dart';

/// `GET /health`: `SELECT 1` no banco. Banco fora → `503 service_unavailable` (`database: down`).
class HealthRoutes {
  HealthRoutes(this.ctx);
  final AppContext ctx;

  Future<Response> health(Request request) async {
    if (!await ctx.db.isUp()) {
      return apiError(503, 'service_unavailable', 'Servidor temporariamente indisponível. Tente novamente em instantes.',
          details: {'database': 'down'});
    }
    return jsonOk({
      'status': 'ok',
      'database': 'ok',
      'contractVersion': Config.contractVersion,
      'serverVersion': Config.serverVersion,
      'time': utc(ctx.now()),
    });
  }
}
