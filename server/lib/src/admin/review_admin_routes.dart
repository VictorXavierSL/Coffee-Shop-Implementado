import 'package:postgres/postgres.dart' show Sql, TxSession;
import 'package:shelf/shelf.dart';

import '../app_context.dart';
import '../http/auth.dart';
import '../http/body_limit.dart';
import '../http/responses.dart';
import '../notifications/notification_service.dart';
import '../orders/delivery_routes.dart';
import '../orders/order_routes.dart';
import '../validation/validator.dart';
import 'admin_text.dart';
import 'audit_log.dart';

/// Revisões pelo Painel de ADM (025 US4): a fila `delivery_reviews` da 016 na ordem de prioridade
/// (divergência → não recebido → aguardando, mais antigo primeiro), o detalhe e a decisão com nota.
/// A primeira decisão vale (R6); os estornos seguem o fluxo idempotente da 007 (R7) e a decisão
/// gera a notificação da 020 do resultado final (R8). As decisões do "cliente ausente" entram com
/// a 028.
class ReviewAdminRoutes {
  ReviewAdminRoutes(this.ctx);
  final AppContext ctx;

  /// Decisões aceitas por motivo da revisão (R7).
  static const decisions = {
    'divergence': {'confirm_delivery', 'not_delivered'},
    'not_received': {'confirm_delivery', 'not_delivered'},
    'refused': {'keep_cancellation', 'refund_all'},
    'awaiting_confirmation': {'complete_now'},
    // 028 T016: "Cliente ausente" marcado pelo entregador.
    'absent': {'wait_retry', 'confirm_delivery', 'cancel_refund', 'refund_all'},
  };

  static QueryFn _txq(TxSession tx) => (sql, [params = const {}]) => tx.execute(Sql.named(sql), parameters: params);

  /// `GET /admin/reviews` — só as abertas, na ordem de prioridade.
  Future<Response> queue(Request request) async {
    final r = await ctx.db.query('''
      SELECT r.order_id, r.reason, r.priority, r.entered_at, u.name, o.total::float8, o.status
        FROM delivery_reviews r
        JOIN orders o ON o.id = r.order_id
        LEFT JOIN users u ON u.id = o.user_id
       WHERE r.decided_at IS NULL
       ORDER BY r.priority, r.entered_at, r.order_id''');
    return jsonOk({
      'items': [
        for (final row in r)
          {
            'orderId': row[0],
            'reason': row[1],
            'priority': row[2],
            'enteredAt': utc(row[3] as DateTime),
            'customerName': row[4] ?? 'Cliente',
            'total': (row[5] as num).toDouble(),
            'status': row[6],
            'decisions': decisions[row[1]]!.toList(),
          },
      ],
    });
  }

  Future<Map<String, Object?>?> _detail(QueryFn q, String id) async {
    final r = await q('''
      SELECT r.reason, r.priority, r.entered_at, r.decided_at, r.decision, r.note, r.decided_by_username,
             o.courier_mark, o.courier_marked_at, o.customer_confirmed_at, u.name, u.username
        FROM delivery_reviews r
        JOIN orders o ON o.id = r.order_id
        LEFT JOIN users u ON u.id = o.user_id
       WHERE r.order_id = @id''', {'id': id});
    if (r.isEmpty) return null;
    final row = r.first;
    final order = await OrderRoutes.orderJson(q, id, now: ctx.now().toUtc());
    DateTime? at(Object? v) => v as DateTime?;
    return {
      'orderId': id,
      'reason': row[0],
      'priority': row[1],
      'enteredAt': utc(row[2] as DateTime),
      'decidedAt': at(row[3]) == null ? null : utc(at(row[3])!),
      'decision': row[4],
      'note': row[5],
      'decidedBy': row[6],
      'decisions': row[3] == null ? decisions[row[0]]!.toList() : const <String>[],
      // A marcação do entregador só o ADM vê (016 FR-025).
      'courierMark': row[7],
      'courierMarkedAt': at(row[8]) == null ? null : utc(at(row[8])!),
      'customerConfirmedAt': at(row[9]) == null ? null : utc(at(row[9])!),
      'customer': {'name': row[10] ?? 'Cliente', 'username': row[11]},
      'order': order,
    };
  }

  /// `GET /admin/reviews/{orderId}`.
  Future<Response> detail(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _notFound();
    final d = await _detail((sql, [p = const {}]) => ctx.db.query(sql, p), id);
    return d == null ? _notFound() : jsonOk(d);
  }

  /// `POST /admin/reviews/{orderId}/decision` `{ decision, note }`.
  Future<Response> decide(Request request, String id) async {
    if (Validator.pathId(id).isNotEmpty) return _notFound();
    final parsed = jsonBody(request);
    if (parsed.error != null) return parsed.error!;
    final b = parsed.json!;
    final decision = b['decision'];
    final problems = [
      if (decision is! String || !decisions.values.any((s) => s.contains(decision))) Validator.field('decision', 'enum'),
      ...AdminText.check(b['note'], 'note', 1, 250, required: true),
    ];
    if (problems.isNotEmpty) return validationError(problems);
    final note = AdminText.clean(b['note'] as String);
    final now = ctx.now().toUtc();
    final outcome = await ctx.db.transaction<Object>((tx) async {
      final q = _txq(tx);
      final review = await q('SELECT reason FROM delivery_reviews WHERE order_id = @id', {'id': id});
      if (review.isEmpty) return 'not_found';
      final reason = review.first[0] as String;
      if (!decisions[reason]!.contains(decision)) return 'not_allowed';
      // R6: a primeira decisão vale.
      final taken = await q('''
        UPDATE delivery_reviews r
           SET decided_at = @now, decision = @d, note = @note, decided_by = @admin,
               decided_by_username = (SELECT username FROM users WHERE id = @admin)
         WHERE r.order_id = @id AND r.decided_at IS NULL
        RETURNING r.order_id''', {'id': id, 'now': now, 'd': decision, 'note': note, 'admin': request.userId});
      if (taken.isEmpty) {
        final who = await q('SELECT decided_by_username, decided_at FROM delivery_reviews WHERE order_id = @id', {'id': id});
        return ('decided', who.first[0] as String?, who.first[1] as DateTime);
      }
      final before = await q('SELECT status FROM orders WHERE id = @id FOR UPDATE', {'id': id});
      final status = before.first[0] as String;
      switch (decision) {
        case 'confirm_delivery' || 'complete_now':
          if (status != 'completed' && status != 'cancelled') {
            await q("UPDATE orders SET status = 'completed', closed_by = 'admin', closed_at = @now WHERE id = @id",
                {'id': id, 'now': now});
            await NotificationService.onStatus(q, id, status, 'completed', now);
          }
        case 'not_delivered':
          // Estorno integral, com a taxa de entrega (FR-011).
          if (status != 'cancelled') await DeliveryRoutes.cancel(q, id, status, 'absent', now, full: true);
        case 'wait_retry':
          // 028: nova tentativa; o prazo da porta só recomeça no próximo "Cheguei".
          if (status != 'completed' && status != 'cancelled') {
            await q('''
              UPDATE orders SET status = 'on_the_way', courier_mark = NULL, courier_marked_at = NULL,
                     at_door_at = NULL WHERE id = @id''', {'id': id});
          }
        case 'cancel_refund':
          // 028: cancela com a política (a taxa de entrega fica, a de cancelamento vale).
          if (status != 'cancelled') await DeliveryRoutes.cancel(q, id, status, 'absent', now);
        case 'refund_all' when reason == 'absent':
          if (status != 'cancelled') await DeliveryRoutes.cancel(q, id, status, 'absent', now, full: true);
        case 'refund_all':
          await _refundAll(q, id, now);
        case _:
          break; // keep_cancellation: nada muda para o cliente.
      }
      final after = (await _detail(q, id))!;
      await AuditLog.record(q,
          adminId: request.userId,
          action: 'review.decision',
          targetType: 'order',
          targetId: id,
          before: {'reason': reason, 'status': status},
          after: {'decision': decision, 'note': note, 'status': (after['order'] as Map?)?['status']},
          now: now);
      return after;
    });
    return switch (outcome) {
      'not_found' => _notFound(),
      'not_allowed' => validationError([Validator.field('decision', 'not_allowed')]),
      (_, final String? by, final DateTime at) => apiError(409, 'review_already_decided',
          'Esta revisão já foi decidida${by == null ? '' : ' por @$by'}.', details: {'decidedBy': by, 'decidedAt': utc(at)}),
      final Map<String, Object?> d => jsonOk(d),
      _ => _notFound(),
    };
  }

  /// "Reembolsar tudo" num pedido recusado: o estorno passa a ser o valor pago inteiro, sem reter
  /// taxa de entrega nem de cancelamento (idempotente pelo `attempt_id`).
  static Future<void> _refundAll(QueryFn q, String id, DateTime now) async {
    await q('''
      INSERT INTO refunds (attempt_id, amount, reason, created_at, kind, status,
                           retained_delivery_fee, retained_cancellation_fee, updated_at)
      SELECT o.payment_attempt_id, o.total, 'refused', @now, 'cancellation', 'processing', 0, 0, @now
        FROM orders o WHERE o.id = @id AND o.payment_attempt_id IS NOT NULL
      ON CONFLICT (attempt_id) DO UPDATE SET amount = EXCLUDED.amount, retained_delivery_fee = 0,
                                             retained_cancellation_fee = 0, updated_at = EXCLUDED.updated_at''',
        {'id': id, 'now': now});
  }

  static Response _notFound() => apiError(404, 'order_not_found', 'Pedido não encontrado.');
}
