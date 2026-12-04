import 'dart:async';

import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../chat/chat_routes.dart';
import '../coupons/coupon_service.dart';
import '../fiscal/invoice_service.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../validation/validator.dart';
import '../notifications/notification_service.dart';
import 'delivery_closing.dart';
import 'order_routes.dart';
import 'refund_policy.dart';

/// Encerramento da entrega (016): "Recebi meu café", porta vista, marcações do entregador e
/// decisão da análise (estas duas por operações de demonstração até a 028 e a 025, onda 7).
class DeliveryRoutes {
  DeliveryRoutes(this.ctx);
  final AppContext ctx;

  Duration get _timeout => ctx.config.deliveryConfirmTimeout;

  static QueryFn _q(TxSession tx) => (sql, [params = const {}]) => tx.execute(Sql.named(sql), parameters: params);

  /// Estado do encerramento com trava (`FOR UPDATE`); `null` se não existe ou é de outra conta.
  static Future<ClosingState?> _load(QueryFn q, String id, {String? ownerId}) async {
    final r = await q('''
      SELECT status, at_door_at, customer_confirmed_at, courier_mark, courier_marked_at, user_id
        FROM orders WHERE id = @id FOR UPDATE''', {'id': id});
    if (r.isEmpty || (ownerId != null && r.first[5] != ownerId)) return null;
    final o = r.first;
    return ClosingState(
      status: o[0] as String,
      atDoorAt: o[1] as DateTime?,
      customerAt: o[2] as DateTime?,
      courierMark: o[3] as String?,
      courierAt: o[4] as DateTime?,
    );
  }

  /// Grava o resultado da regra (status, confirmações, fila e, se cancelado, o reembolso).
  static Future<bool> apply(QueryFn q, String id, ClosingState before, Closing c, DateTime now) async {
    final changed = c.status != before.status || c.customerAt != null || c.courierMark != null;
    if (!changed) return false;
    await q('''
      UPDATE orders SET status = @status,
             customer_confirmed_at = COALESCE(@customerAt, customer_confirmed_at),
             courier_mark = COALESCE(@mark, courier_mark),
             courier_marked_at = CASE WHEN @mark::text IS NULL THEN courier_marked_at ELSE @now END,
             closed_by = COALESCE(@closedBy, closed_by),
             closed_at = CASE WHEN @closedBy::text IS NULL THEN closed_at ELSE @now END
       WHERE id = @id''', {
      'id': id,
      'status': c.status,
      'customerAt': c.customerAt,
      'mark': c.courierMark,
      'closedBy': c.closedBy,
      'now': now,
    });
    // 020: só o que o cliente vê (FR-010). A divergência escondida não gera aviso; o "não
    // encontrou você" só quando o cliente ainda não disse que recebeu.
    if (c.cancelReason == null) await NotificationService.onStatus(q, id, before.status, c.status, now);
    if (c.courierMark == 'absent' && before.customerAt == null && c.status == 'at_door') {
      await NotificationService.emit(q, id, 'courier_absent_retry', now);
    }
    final review = c.review;
    if (review != null) {
      await q('''
        INSERT INTO delivery_reviews (order_id, reason, priority, entered_at)
        VALUES (@id, @reason, @priority, @now)
        ON CONFLICT (order_id) DO UPDATE SET reason = EXCLUDED.reason, priority = EXCLUDED.priority,
          entered_at = EXCLUDED.entered_at, decided_at = NULL, decision = NULL
         WHERE delivery_reviews.decided_at IS NOT NULL OR EXCLUDED.priority <= delivery_reviews.priority''',
          {'id': id, 'reason': review.reason, 'priority': review.priority, 'now': now});
    }
    if (c.status == 'completed') {
      await q('''
        UPDATE delivery_reviews SET decided_at = @now, decision = 'close'
         WHERE order_id = @id AND reason = 'awaiting_confirmation' AND decided_at IS NULL''', {'id': id, 'now': now});
    }
    if (c.cancelReason != null) await cancel(q, id, before.status, c.cancelReason!, now);
    return true;
  }

  /// Cancela com o reembolso da `RefundPolicy` (gravado `processing`; a 017 estorna) e devolve o
  /// cupom (016 A-1).
  static Future<void> cancel(QueryFn q, String id, String stage, String reason, DateTime now, {bool full = false}) async {
    await q('''
      UPDATE orders SET status = 'cancelled', cancel_reason = @reason, cancelled_at = @now,
             closed_by = 'cancelled', closed_at = @now, cancelled_stage = @stage WHERE id = @id''',
        {'id': id, 'reason': reason, 'now': now, 'stage': stage}); // 027: etapa do cancelamento
    await NotificationService.emit(q, id, reason == 'customer' ? 'order_cancelled' : 'delivery_cancelled', now); // 020
    final r = await q('''
      SELECT payment_attempt_id, (total * 100)::int, (delivery_fee * 100)::int, cancellation_fee_percent
        FROM orders WHERE id = @id''', {'id': id});
    final o = r.first;
    final fee = o[2] as int;
    final policy = RefundPolicy.compute(
      paidProductsCents: (o[1] as int) - fee,
      deliveryFeeCents: fee,
      stage: stage,
      cancellationFeePercent: num.parse('${o[3]}'),
      full: full,
    );
    if (o[0] != null) {
      await q('''
        INSERT INTO refunds (attempt_id, amount, reason, created_at, kind, status,
                             retained_delivery_fee, retained_cancellation_fee, updated_at)
        VALUES (@attempt, @amount, @reason, @now, 'cancellation', 'processing', @delivery, @cancel, @now)
        ON CONFLICT (attempt_id) DO NOTHING''', {
        'attempt': o[0],
        'amount': OrderRoutes.numeric(policy.amountCents),
        'reason': reason,
        'now': now,
        'delivery': OrderRoutes.numeric(policy.retainedDeliveryCents),
        'cancel': OrderRoutes.numeric(policy.retainedCancellationCents),
      });
    }
    await CouponService.restore(q, id, now);
    await InvoiceService.cancel(q, id, now, 'order_cancelled'); // 018 FR-011
  }

  Future<Response> _respond(String id) async {
    final order = await OrderRoutes.orderJson(ctx.db.query, id, now: ctx.now().toUtc());
    return order == null ? _notFound() : jsonOk(order);
  }

  static Response _notFound() => apiError(404, 'order_not_found', 'Pedido não encontrado.');
  static Response _invalidState() =>
      apiError(409, 'invalid_order_state', 'Esta ação não vale para o pedido agora. Atualize a tela.');

  /// Evento de encerramento sobre um pedido do cliente (dentro de uma transação com trava).
  Future<Response> _event(String userId, String id, ClosingEvent event) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    final now = ctx.now().toUtc();
    final outcome = await ctx.db.transaction<String>((tx) async {
      final q = _q(tx);
      final s = await _load(q, id, ownerId: userId);
      if (s == null) return 'not_found';
      final Closing c;
      try {
        c = DeliveryClosing.next(s, event, now: now, timeout: _timeout);
      } on InvalidOrderState {
        return 'invalid';
      }
      await apply(q, id, s, c, now);
      return 'ok';
    });
    return switch (outcome) { 'not_found' => _notFound(), 'invalid' => _invalidState(), _ => _respond(id) };
  }

  /// `POST /orders/{id}/received` — "Recebi meu café" (idempotente).
  Future<Response> received(Request request, String id) => _event(request.userId, id, ClosingEvent.customer);

  /// `POST /orders/{id}/door-seen` — a animação da porta tocou (idempotente).
  Future<Response> doorSeen(Request request, String id) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    final r = await ctx.db.query('''
      UPDATE orders SET door_seen_at = COALESCE(door_seen_at, @now)
       WHERE id = @id AND user_id = @user RETURNING id''', {'id': id, 'user': request.userId, 'now': ctx.now().toUtc()});
    return r.isEmpty ? _notFound() : Response(204);
  }

  /// `POST /demo/orders/{id}/courier` — **Simulado**: marcação do entregador (a 028 troca).
  Future<Response> courier(Request request, String id) async {
    if (!ctx.config.demoMode) return demoDisabled();
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final event = switch (parsed.json!['mark']) {
      'delivered' => ClosingEvent.courierDelivered,
      'absent' => ClosingEvent.courierAbsent,
      'refused' => ClosingEvent.courierRefused,
      _ => null,
    };
    if (event == null) return validationError([Validator.field('mark', 'enum')]);
    return _event(request.userId, id, event);
  }

  /// `POST /demo/orders/{id}/review` — **Simulado**: decisão da análise (a 025 troca).
  Future<Response> review(Request request, String id) async {
    if (!ctx.config.demoMode) return demoDisabled();
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final decision = parsed.json!['decision'];
    if (decision is! String || !const {'retry', 'cancel', 'cancel_full_refund', 'close'}.contains(decision)) {
      return validationError([Validator.field('decision', 'enum')]);
    }
    final now = ctx.now().toUtc();
    final outcome = await ctx.db.transaction<String>((tx) async {
      final q = _q(tx);
      final s = await _load(q, id, ownerId: request.userId);
      if (s == null) return 'not_found';
      final open = await q('SELECT 1 FROM delivery_reviews WHERE order_id = @id AND decided_at IS NULL', {'id': id});
      if (open.isEmpty || s.status == 'cancelled' || s.status == 'completed') return 'invalid';
      switch (decision) {
        case 'retry':
          // Nova tentativa (FR-026): volta a "Saiu para entrega", sem a marcação anterior.
          await q('''
            UPDATE orders SET status = 'on_the_way', courier_mark = NULL, courier_marked_at = NULL,
                   at_door_at = NULL, out_for_delivery_at = @now WHERE id = @id''', {'id': id, 'now': now});
        case 'cancel' || 'cancel_full_refund':
          await cancel(q, id, s.status, 'absent', now, full: decision == 'cancel_full_refund');
        case _:
          await q("UPDATE orders SET status = 'completed', closed_by = 'both', closed_at = @now WHERE id = @id",
              {'id': id, 'now': now});
          await NotificationService.onStatus(q, id, s.status, 'completed', now);
      }
      await q('UPDATE delivery_reviews SET decided_at = @now, decision = @d WHERE order_id = @id',
          {'id': id, 'now': now, 'd': decision});
      return 'ok';
    });
    return switch (outcome) { 'not_found' => _notFound(), 'invalid' => _invalidState(), _ => _respond(id) };
  }

  /// `POST /demo/deliveries/sweep` — **Simulado**: aplica os prazos agora (ou num `now` dado).
  Future<Response> sweep(Request request) async {
    if (!ctx.config.demoMode) return demoDisabled();
    final parsed = jsonBody(request, allowEmpty: true);
    if (parsed.error != null) return parsed.error!;
    final raw = parsed.json?['now'];
    DateTime now = ctx.now().toUtc();
    if (raw != null) {
      final at = raw is String ? DateTime.tryParse(raw) : null;
      if (at == null) return validationError([Validator.field('now', 'format')]);
      now = at.toUtc();
    }
    return jsonOk({'closed': await sweepAll(ctx, now)});
  }

  /// Prazos de todos os pedidos na porta ou entregues; devolve quantos mudaram.
  static Future<int> sweepAll(AppContext ctx, DateTime now) async {
    // 028 R3: o trajeto do GPS é apagado 24 h depois da conclusão da entrega.
    await ctx.db.query('''
      DELETE FROM courier_positions p USING orders o
       WHERE o.id = p.order_id AND o.closed_at IS NOT NULL AND o.closed_at < @limit''', {'limit': now.subtract(const Duration(hours: 24))});
    await ChatRoutes.sweep(ctx.db.query, now); // 029 R7: conversas encerradas há mais de 6 meses
    final open = await ctx.db.query("SELECT id FROM orders WHERE status IN ('at_door', 'delivered')");
    var changed = 0;
    for (final row in open) {
      if (await tick(ctx, row[0] as String, now)) changed++;
    }
    return changed;
  }

  /// Prazos de um pedido (também na leitura, R3).
  static Future<bool> tick(AppContext ctx, String id, DateTime now) => ctx.db.transaction<bool>((tx) async {
        final q = _q(tx);
        final s = await _load(q, id);
        if (s == null || (s.status != 'at_door' && s.status != 'delivered')) return false;
        final c = DeliveryClosing.next(s, ClosingEvent.tick, now: now, timeout: ctx.config.deliveryConfirmTimeout);
        return apply(q, id, s, c, now);
      });
}

/// Aplica os prazos a cada `DELIVERY_SWEEP_SECONDS` (como o `PixSettler`).
class DeliverySweeper {
  DeliverySweeper(this.ctx);
  final AppContext ctx;
  Timer? _timer;
  bool _running = false;

  void start() {
    _timer ??= Timer.periodic(ctx.config.deliverySweepInterval, (_) async {
      if (_running) return;
      _running = true;
      try {
        await DeliveryRoutes.sweepAll(ctx, ctx.now().toUtc());
      } on Object catch (e) {
        ctx.log('${DateTime.now().toUtc().toIso8601String()} varredura das entregas falhou: $e');
      } finally {
        _running = false;
      }
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
