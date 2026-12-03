import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/responses.dart';
import '../seed/seed_base.dart';

/// `POST /demo/reset` (o avanço de pedido fica em `OrderRoutes.advance`).
class DemoRoutes {
  DemoRoutes(this.ctx, this.seed);
  final AppContext ctx;
  final SeedBase seed;

  /// Só com `DEMO_MODE=true`, `DEMO_RESET_KEY` não vazio e `X-Demo-Key` igual.
  Future<Response> reset(Request request) async {
    final expected = ctx.config.demoResetKey;
    final given = request.headers['x-demo-key'];
    if (!ctx.config.demoMode || expected.isEmpty || given == null || !constantTimeEquals(given, expected)) {
      ctx.log('${utc(DateTime.now())} reset de demonstração recusado');
      return demoDisabled();
    }
    final took = await seed.reset();
    await ctx.db.cleanup(ctx.now());
    ctx.log('${utc(DateTime.now())} banco restaurado ao seed em ${took.inMilliseconds} ms');
    return noContent();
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
