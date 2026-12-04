import 'dart:async';

import 'package:postgres/postgres.dart';

import '../app_context.dart';
import '../auth/session_service.dart';
import '../http/responses.dart';
import '../notifications/notification_service.dart';
import '../orders/order_routes.dart' show QueryFn;

/// Emissão e cancelamento da nota (018 R3). A emissão acontece **fora** da transação do pagamento
/// e nunca derruba o pedido: se o emissor falhar, a nota fica em processamento e o
/// [InvoiceRetrier] tenta de novo.
abstract final class InvoiceService {
  /// Status em que o pagamento não foi aprovado (sem nota).
  static const unpaid = {'awaiting_payment', 'not_paid'};

  /// Garante a nota do pedido (idempotente; uma por pedido).
  static Future<void> ensure(AppContext ctx, String orderId) async {
    try {
      final now = ctx.now().toUtc();
      final o = await ctx.db.query('''
        SELECT o.status, i.status FROM orders o LEFT JOIN invoices i ON i.order_id = o.id WHERE o.id = @id''',
          {'id': orderId});
      if (o.isEmpty || unpaid.contains(o.first[0])) return;
      final invoiceStatus = o.first[1] as String?;
      if (invoiceStatus == 'issued' || invoiceStatus == 'cancelled') return;
      if (invoiceStatus == null) {
        await ctx.db.query('''
          INSERT INTO invoices (id, order_id, status, created_at) VALUES (@id, @order, 'processing', @now)
          ON CONFLICT (order_id) DO NOTHING''', {'id': 'nf_${SessionService.randomToken(9)}', 'order': orderId, 'now': now});
      }
      await ctx.db.transaction((tx) async {
        Future<Result> q(String sql, [Map<String, Object?> p = const {}]) => tx.execute(Sql.named(sql), parameters: p);
        final r = await q("SELECT number FROM invoices WHERE order_id = @id AND status = 'processing' FOR UPDATE SKIP LOCKED",
            {'id': orderId});
        if (r.isEmpty) return;
        var number = r.first[0] as int?;
        if (number == null) {
          number = (await q("SELECT nextval('invoice_number_seq')::int")).first[0] as int;
          await q('UPDATE invoices SET number = @n WHERE order_id = @id', {'n': number, 'id': orderId});
        }
        final settings = await q("SELECT value FROM settings WHERE key = 'fiscal_cnpj'");
        final cnpj = settings.isEmpty ? '99999999000191' : settings.first[0] as String;
        try {
          final issued = await ctx.fiscalIssuer.issue(cnpj: cnpj, series: 1, number: number, at: now);
          await q('''
            UPDATE invoices SET status = 'issued', access_key = @k, protocol = @p, issued_at = @at, attempts = attempts + 1
             WHERE order_id = @id''', {'k': issued.accessKey, 'p': issued.protocol, 'at': issued.issuedAt, 'id': orderId});
          // Pedido cancelado enquanto a nota processava: emitida e já cancelada.
          if (o.first[0] == 'cancelled') await cancel(q, orderId, now, 'order_cancelled');
          if (o.first[0] != 'cancelled') await NotificationService.emit(q, orderId, 'invoice_issued', now); // 020
          ctx.log('${utc(now)} nota do pedido $orderId: emitida (demonstração)');
        } catch (_) {
          await q('UPDATE invoices SET attempts = attempts + 1 WHERE order_id = @id', {'id': orderId});
          ctx.log('${utc(now)} nota do pedido $orderId: emissor indisponível, nova tentativa depois');
        }
      });
    } catch (_) {
      // Nunca derruba o pedido (FR-012).
    }
  }

  /// Cancela a nota emitida (017 FR-017; 016 recusado e ausente). Em processamento, só marca.
  static Future<void> cancel(QueryFn q, String orderId, DateTime now, String reason) => q('''
      UPDATE invoices SET status = 'cancelled', cancelled_at = @now, cancel_reason = @reason
       WHERE order_id = @id AND status <> 'cancelled' ''', {'id': orderId, 'now': now, 'reason': reason});
}

/// Nova tentativa da emissão e notas que faltam (pedidos aprovados sem nota, como os do seed).
class InvoiceRetrier {
  InvoiceRetrier(this.ctx);
  final AppContext ctx;
  Timer? _timer;

  void start() => _timer ??= Timer.periodic(ctx.config.fiscalRetryInterval, (_) => tick());

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<int> tick() async {
    try {
      final r = await ctx.db.query('''
        SELECT o.id FROM orders o LEFT JOIN invoices i ON i.order_id = o.id
         WHERE o.status NOT IN ('awaiting_payment', 'not_paid')
           AND (i.order_id IS NULL AND o.status <> 'cancelled' OR i.status = 'processing')
         ORDER BY o.created_at LIMIT 100''');
      for (final row in r) {
        await InvoiceService.ensure(ctx, row[0] as String);
      }
      return r.length;
    } catch (_) {
      return 0;
    }
  }
}
