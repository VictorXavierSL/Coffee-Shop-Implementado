import 'dart:async';

import 'package:postgres/postgres.dart';

import '../app_context.dart';
import '../http/responses.dart';
import 'pix_service.dart';

/// Tarefa de fundo do Pix (015 research R3): a cada segundo, aplica a resposta do banco simulado
/// e a expiração das cobranças que venceram. Cada cobrança numa transação curta, com
/// `FOR UPDATE SKIP LOCKED`: se uma rota estiver com ela, fica para a próxima volta.
class PixSettler {
  PixSettler(this.ctx, {this.every = const Duration(seconds: 1)});
  final AppContext ctx;
  final Duration every;
  Timer? _timer;
  bool _running = false;

  void start() => _timer ??= Timer.periodic(every, (_) => tick());

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Uma volta. Devolve quantas cobranças mudaram (os testes chamam direto, sem o `Timer`).
  Future<int> tick() async {
    if (_running) return 0;
    _running = true;
    try {
      final now = ctx.now().toUtc();
      final due = await ctx.db.query('''
        SELECT pc.id, o.user_id FROM pix_charges pc JOIN orders o ON o.id = pc.order_id
         WHERE pc.status = 'awaiting' AND (pc.settles_at <= @now OR pc.expires_at <= @now)
         ORDER BY pc.created_at LIMIT 100''', {'now': now});
      var changed = 0;
      for (final row in due) {
        final done = await ctx.db.transaction<bool>((tx) async {
          Future<Result> q(String sql, [Map<String, Object?> p = const {}]) => tx.execute(Sql.named(sql), parameters: p);
          final charge = await PixService.lockIfFree(q, row[0] as String);
          if (charge == null) return false;
          await PixService.resolve(q, charge, now, userId: row[1] as String);
          if (charge.status != 'awaiting') ctx.log('${utc(now)} pix ${charge.orderId}: ${charge.status}');
          return charge.status != 'awaiting';
        });
        if (done) changed++;
      }
      return changed;
    } catch (e) {
      // Banco fora do ar por um instante: tenta de novo na próxima volta, sem derrubar o servidor.
      ctx.log('${utc(DateTime.now())} pix: tarefa de fundo falhou, nova tentativa em ${every.inSeconds} s');
      return 0;
    } finally {
      _running = false;
    }
  }
}
