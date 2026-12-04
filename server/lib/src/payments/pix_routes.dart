import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../fiscal/invoice_service.dart';
import '../http/auth.dart';
import '../http/responses.dart';
import '../orders/order_routes.dart';
import '../validation/validator.dart';
import 'pix_service.dart';

/// `GET /orders/{id}/pix`, `POST .../renew`, `POST .../cancel` e o atalho
/// `POST /demo/orders/{id}/pix/settle` (015 contrato). Só pedidos do próprio token (research R8).
class PixRoutes {
  PixRoutes(this.ctx);
  final AppContext ctx;

  /// Só lê (research R3): quem muda o Pix é o `PixSettler` ou um `POST`.
  Future<Response> get(Request request, String id) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    if (!await _owns(ctx.db.query, id, request.userId)) return _orderNotFound();
    final pix = await PixService.latestJson(ctx.db.query, id, ctx.now().toUtc());
    return pix == null ? _pixNotFound() : jsonOk(pix);
  }

  /// "Gerar novo Pix": com o anterior expirado (ou ainda aguardando), mesmo pedido, código novo.
  Future<Response> renew(Request request, String id) => _locked(request, id, (q, charge, now) async {
        switch (charge.status) {
          case 'paid':
            return _alreadyPaid();
          case 'declined' || 'cancelled':
            return apiError(409, 'pix_not_renewable', 'Este Pix não pode ser gerado de novo. Volte ao carrinho.');
          case 'awaiting':
            await PixService.finish(q, charge, now,
                status: 'cancelled', attemptStatus: 'cancelled', reason: PixService.cancelledReason);
        }
        final order = await q('SELECT (total * 100)::int FROM orders WHERE id = @id', {'id': id});
        final cents = order.first[0] as int;
        final scenarios = await q('''
          SELECT p.payment_scenario FROM order_items i JOIN products p ON p.id = i.product_id
           WHERE i.order_id = @id''', {'id': id});
        final attempt = await OrderRoutes.insertAttempt(q,
            orderId: id, method: 'pix', amountCents: cents, status: 'pending', now: now);
        await PixService.create(q,
            gateway: ctx.pixGateway,
            orderId: id,
            attemptId: attempt,
            amountCents: cents,
            scenarios: [for (final r in scenarios) r[0] as String?],
            cartLineIds: charge.cartLineIds,
            expiry: ctx.config.pixExpiry,
            now: now);
        await q("UPDATE orders SET status = 'awaiting_payment' WHERE id = @id AND status = 'not_paid'", {'id': id});
        return jsonCreated((await PixService.latestJson(q, id, now))!);
      });

  /// "Escolher outra forma de pagamento": cancela o Pix aguardando; repetir devolve o mesmo.
  Future<Response> cancel(Request request, String id) => _locked(request, id, (q, charge, now) async {
        if (charge.status == 'paid') return _alreadyPaid();
        if (charge.status == 'awaiting') {
          await PixService.finish(q, charge, now,
              status: 'cancelled', attemptStatus: 'cancelled', reason: PixService.cancelledReason);
        }
        return jsonOk((await PixService.latestJson(q, id, now))!);
      });

  /// Atalho "Simular pagamento agora" (DEMO_MODE): o banco responde já, com o resultado sorteado.
  Future<Response> settle(Request request, String id) async {
    if (!ctx.config.demoMode) return demoDisabled();
    final response = await _locked(request, id, (q, charge, now) async {
      if (charge.status != 'awaiting') {
        return apiError(409, 'pix_not_awaiting', 'Este Pix não está mais aguardando pagamento.');
      }
      await PixService.settle(q, charge, now, userId: request.userId);
      ctx.log('${utc(now)} pix ${charge.orderId}: ${charge.status} (atalho de demonstração)');
      return jsonOk((await PixService.latestJson(q, id, now))!);
    });
    await InvoiceService.ensure(ctx, id); // 018
    return response;
  }

  /// `POST /demo/pix/{orderId}/expiring` (DEMO_MODE, 020): o aviso de 2 minutos agora, para testar.
  /// Pix já pago, recusado ou expirado → nenhum aviso (`notified: false`).
  Future<Response> expiring(Request request, String id) async {
    if (!ctx.config.demoMode) return demoDisabled();
    return _locked(request, id, (q, charge, now) async => jsonOk({'notified': await PixService.notifyExpiring(q, charge, now)}));
  }

  /// Valida o caminho, confere o dono, trava a cobrança mais recente e aplica o que já venceu
  /// antes de [action], tudo numa transação.
  Future<Response> _locked(
    Request request,
    String id,
    Future<Response> Function(QueryFn q, PixCharge charge, DateTime now) action,
  ) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    final userId = request.userId;
    final now = ctx.now().toUtc();
    return ctx.db.transaction<Response>((tx) async {
      Future<Result> q(String sql, [Map<String, Object?> p = const {}]) => tx.execute(Sql.named(sql), parameters: p);
      if (!await _owns(q, id, userId)) return _orderNotFound();
      final charge = await PixService.lockLatest(q, id);
      if (charge == null) return _pixNotFound();
      await PixService.resolve(q, charge, now, userId: userId);
      return action(q, charge, now);
    });
  }

  static Future<bool> _owns(QueryFn q, String orderId, String userId) async =>
      (await q('SELECT 1 FROM orders WHERE id = @id AND user_id = @user', {'id': orderId, 'user': userId})).isNotEmpty;

  static Response _orderNotFound() => apiError(404, 'order_not_found', 'Pedido não encontrado.');
  static Response _pixNotFound() => apiError(404, 'pix_not_found', 'Este pedido não tem Pix.');
  static Response _alreadyPaid() => apiError(409, 'pix_already_paid', 'Este Pix já foi pago.');
}
