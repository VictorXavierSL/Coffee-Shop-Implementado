import 'dart:async';

import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/auth.dart';
import '../http/responses.dart';
import '../notifications/notification_service.dart';
import '../validation/validator.dart';
import 'delivery_routes.dart';
import 'order_routes.dart';
import 'refund_policy.dart';

/// Cancelamento pelo cliente e reembolso (017): prévia, cancelar, solicitar o reembolso e a
/// demonstração que adianta o banco simulado.
class CancelRoutes {
  CancelRoutes(this.ctx);
  final AppContext ctx;

  /// Etapas em que o cliente ainda pode cancelar (FR-001).
  static const allowedStages = {'placed', 'preparing', 'awaiting_courier'};

  static const alreadyOut = 'Seu pedido já saiu para entrega e não pode mais ser cancelado.';

  static QueryFn _q(TxSession tx) => (sql, [params = const {}]) => tx.execute(Sql.named(sql), parameters: params);

  static Response _notFound() => apiError(404, 'order_not_found', 'Pedido não encontrado.');

  /// Pedido do cliente com os valores para a política (`lock` = `FOR UPDATE`).
  static Future<({String status, String? cancelReason, int paidProducts, int deliveryFee, num percent, String? attempt})?>
      _load(QueryFn q, String id, String userId, {bool lock = false}) async {
    final r = await q('''
      SELECT status, cancel_reason, (total * 100)::int, (delivery_fee * 100)::int, cancellation_fee_percent,
             payment_attempt_id, user_id
        FROM orders WHERE id = @id ${lock ? 'FOR UPDATE' : ''}''', {'id': id});
    if (r.isEmpty || r.first[6] != userId) return null;
    final o = r.first;
    final fee = o[3] as int;
    return (
      status: o[0] as String,
      cancelReason: o[1] as String?,
      paidProducts: (o[2] as int) - fee,
      deliveryFee: fee,
      percent: num.parse('${o[4]}'),
      attempt: o[5] as String?,
    );
  }

  static String? _blocked(String status) => switch (status) {
        _ when allowedStages.contains(status) => null,
        'cancelled' => 'already_cancelled',
        'awaiting_payment' || 'not_paid' => 'not_paid',
        _ => 'already_out',
      };

  /// `GET /orders/{id}/cancellation` — prévia; nada é gravado.
  Future<Response> quote(Request request, String id) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    final o = await _load(ctx.db.query, id, request.userId);
    if (o == null) return _notFound();
    final reason = _blocked(o.status);
    final p = RefundPolicy.compute(
        paidProductsCents: o.paidProducts, deliveryFeeCents: o.deliveryFee, stage: o.status, cancellationFeePercent: o.percent);
    return jsonOk({
      'allowed': reason == null,
      'reason': reason,
      'refundAmount': p.amountCents / 100,
      'retainedDeliveryFee': p.retainedDeliveryCents / 100,
      'retainedCancellationFee': p.retainedCancellationCents / 100,
      'feePercent': o.percent,
    });
  }

  /// `POST /orders/{id}/cancel` — pela etapa do momento; repetir devolve o mesmo.
  Future<Response> cancel(Request request, String id) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    final now = ctx.now().toUtc();
    final outcome = await ctx.db.transaction<String>((tx) async {
      final q = _q(tx);
      final o = await _load(q, id, request.userId, lock: true);
      if (o == null) return 'not_found';
      if (o.status == 'cancelled' && o.cancelReason == 'customer') return 'ok';
      if (!allowedStages.contains(o.status)) return 'blocked';
      await DeliveryRoutes.cancel(q, id, o.status, 'customer', now);
      return 'ok';
    });
    if (outcome == 'ok') ctx.log('${utc(now)} pedido $id: cancelado pelo cliente');
    return switch (outcome) {
      'not_found' => _notFound(),
      'blocked' => apiError(409, 'cancel_not_allowed', alreadyOut),
      _ => _respond(id),
    };
  }

  /// `POST /orders/{id}/refund` — "Solicitar reembolso" (exige `Idempotency-Key`).
  Future<Response> refund(Request request, String id) async {
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    final key = request.headers['idempotency-key'];
    if (key == null || !Validator.idempotencyKey.hasMatch(key)) {
      return validationError([Validator.field('Idempotency-Key', key == null ? 'required' : 'format')]);
    }
    final now = ctx.now().toUtc();
    final step = await ctx.db.transaction<({String outcome, String? attempt, int amount})>((tx) async {
      final q = _q(tx);
      final o = await _load(q, id, request.userId, lock: true);
      if (o == null) return (outcome: 'not_found', attempt: null, amount: 0);
      final r = await q('''
        SELECT status, idempotency_key, (amount * 100)::int FROM refunds
         WHERE attempt_id = @a AND kind = 'cancellation' FOR UPDATE''', {'a': o.attempt});
      if (r.isEmpty) return (outcome: 'unavailable', attempt: null, amount: 0);
      final status = r.first[0] as String;
      final amount = r.first[2] as int;
      // Já pedido ou concluído: devolve o estado atual, sem segundo estorno (R3).
      if (status == 'requested' || status == 'refunded') return (outcome: 'ok', attempt: null, amount: amount);
      if (status != 'available' && status != 'failed') return (outcome: 'unavailable', attempt: null, amount: amount);
      await q('''
        UPDATE refunds SET status = 'requested', idempotency_key = @k, updated_at = @now
         WHERE attempt_id = @a''', {'a': o.attempt, 'k': key, 'now': now});
      return (outcome: 'go', attempt: o.attempt, amount: amount);
    });
    switch (step.outcome) {
      case 'not_found':
        return _notFound();
      case 'unavailable':
        return apiError(409, 'refund_not_available', 'O reembolso ainda não está disponível. Aguarde um instante.');
      case 'go':
        var ok = true;
        try {
          await ctx.paymentGateway.refund(step.attempt!, 'customer', amountCents: step.amount);
        } on Object {
          ok = false;
        }
        await ctx.db.query('UPDATE refunds SET status = @s, updated_at = @now WHERE attempt_id = @a',
            {'s': ok ? 'refunded' : 'failed', 'now': ctx.now().toUtc(), 'a': step.attempt});
        if (ok) await NotificationService.emitForAttempt(ctx.db.query, step.attempt!, 'refund_completed', ctx.now().toUtc()); // 020
        ctx.log('${utc(now)} pedido $id: reembolso ${ok ? 'concluído' : 'falhou'}');
    }
    return _respond(id);
  }

  /// `POST /demo/orders/{id}/cancellation/settle` — **Simulado**: o banco confirma agora.
  Future<Response> settle(Request request, String id) async {
    if (!ctx.config.demoMode) return demoDisabled();
    final problems = Validator.pathId(id);
    if (problems.isNotEmpty) return validationError(problems);
    final o = await _load(ctx.db.query, id, request.userId);
    if (o == null) return _notFound();
    final settled = await ctx.db.query('''
      UPDATE refunds SET status = 'available', updated_at = @now
       WHERE attempt_id = @a AND kind = 'cancellation' AND status = 'processing' RETURNING attempt_id''',
        {'a': o.attempt, 'now': ctx.now().toUtc()});
    if (settled.isNotEmpty) await NotificationService.emitForAttempt(ctx.db.query, o.attempt!, 'refund_available', ctx.now().toUtc());
    return _respond(id);
  }

  Future<Response> _respond(String id) async {
    final order = await OrderRoutes.orderJson(ctx.db.query, id, now: ctx.now().toUtc());
    return order == null ? _notFound() : jsonOk(order);
  }
}

/// Banco simulado do cancelamento (017 R4): `processing → available` depois da espera do banco
/// (`PAYMENT_DELAY_MS`, o mínimo da faixa).
class CancellationSettler {
  CancellationSettler(this.ctx, {this.every = const Duration(seconds: 1)});
  final AppContext ctx;
  final Duration every;
  Timer? _timer;

  void start() => _timer ??= Timer.periodic(every, (_) => tick());

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<int> tick() async {
    try {
      final due = ctx.now().toUtc().subtract(ctx.config.paymentDelayMin);
      final r = await ctx.db.query('''
        UPDATE refunds SET status = 'available', updated_at = @now
         WHERE kind = 'cancellation' AND status = 'processing' AND updated_at <= @due RETURNING attempt_id''',
          {'now': ctx.now().toUtc(), 'due': due});
      for (final row in r) {
        await NotificationService.emitForAttempt(ctx.db.query, row[0] as String, 'refund_available', ctx.now().toUtc());
      }
      return r.length;
    } catch (_) {
      return 0;
    }
  }
}
