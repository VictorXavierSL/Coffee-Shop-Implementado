import 'dart:math';

import 'package:postgres/postgres.dart';

import '../coupons/coupon_service.dart';
import '../http/responses.dart';
import '../notifications/notification_service.dart';
import '../orders/order_routes.dart';
import 'payment_gateway.dart';
import 'pix_gateway.dart';

/// Cobrança Pix travada (`FOR UPDATE`) e o que se pode fazer com ela (015 data-model,
/// "Transições"). Estados finais nunca mudam; quem travar a linha primeiro decide.
class PixCharge {
  PixCharge._(this.row);
  final Map<String, dynamic> row;

  String get id => row['id'] as String;
  String get orderId => row['order_id'] as String;
  String get attemptId => row['attempt_id'] as String;
  String get status => row['status'] as String;
  String get outcome => row['outcome'] as String;
  DateTime get settlesAt => row['settles_at'] as DateTime;
  DateTime get expiresAt => row['expires_at'] as DateTime;
  List<String> get cartLineIds => (row['cart_line_ids'] as List).cast<String>();
}

abstract final class PixService {
  static const expiredReason = 'O Pix expirou. Nenhum valor foi cobrado.';
  static const cancelledReason = 'Pix cancelado. Nenhum valor foi cobrado.';

  static const _columns = '''
    id, order_id, attempt_id, code, (amount * 100)::int AS amount, status, outcome, cart_line_ids,
    settles_at, expires_at''';

  /// Cria a cobrança do pedido (dentro da transação do pedido ou do "Gerar novo Pix").
  static Future<void> create(
    QueryFn q, {
    required PixGateway gateway,
    required String orderId,
    required String attemptId,
    required int amountCents,
    required List<String?> scenarios,
    required List<String> cartLineIds,
    required Duration expiry,
    required DateTime now,
  }) async {
    final issue = gateway.issue(amountCents: amountCents, scenarios: scenarios);
    final seq = await q("SELECT nextval('pix_charge_seq')");
    await q('''
      INSERT INTO pix_charges (id, order_id, attempt_id, txid, code, amount, status, outcome, cart_line_ids,
                               settles_at, expires_at, created_at)
      VALUES (@id, @order, @attempt, @txid, @code, @amount, 'awaiting', @outcome, @lines,
              @settles, @expires, @now)''', {
      'id': 'pix_${seq.first[0]}',
      'order': orderId,
      'attempt': attemptId,
      'txid': issue.txid,
      'code': issue.code,
      'amount': OrderRoutes.numeric(amountCents),
      'outcome': issue.outcome.name,
      'lines': TypedValue(Type.textArray, cartLineIds),
      'settles': now.add(issue.settleAfter),
      'expires': now.add(expiry),
      'now': now,
    });
  }

  /// Cobrança mais recente do pedido, travada. `null` = pedido sem Pix.
  ///
  /// 009 T011: quem esperou a trava pode acordar com uma cobrança que já não é a mais recente
  /// (outra chamada gerou um Pix novo enquanto isso). Seguir com ela dava `500` (Pix ativo
  /// duplicado ou deadlock) em "Gerar novo Pix" repetido ao mesmo tempo; então confere de novo e,
  /// se mudou, trava a mais nova.
  static Future<PixCharge?> lockLatest(QueryFn q, String orderId) async {
    while (true) {
      final r = await q('''
        SELECT $_columns FROM pix_charges WHERE order_id = @order
         ORDER BY created_at DESC, length(id) DESC, id DESC LIMIT 1 FOR UPDATE''', {'order': orderId});
      if (r.isEmpty) return null;
      final charge = PixCharge._(r.first.toColumnMap());
      final latest = await q('''
        SELECT id FROM pix_charges WHERE order_id = @order
         ORDER BY created_at DESC, length(id) DESC, id DESC LIMIT 1''', {'order': orderId});
      if (latest.first[0] == charge.id) return charge;
    }
  }

  /// A mesma, travada só se ninguém estiver com ela (`SKIP LOCKED`, para o `PixSettler`).
  static Future<PixCharge?> lockIfFree(QueryFn q, String id) async {
    final r = await q("SELECT $_columns FROM pix_charges WHERE id = @id AND status = 'awaiting' FOR UPDATE SKIP LOCKED",
        {'id': id});
    return r.isEmpty ? null : PixCharge._(r.first.toColumnMap());
  }

  /// Aplica o que já venceu: a resposta do banco (antes do prazo) ou a expiração.
  static Future<void> resolve(QueryFn q, PixCharge charge, DateTime now, {required String userId}) async {
    if (charge.status != 'awaiting') return;
    if (!charge.settlesAt.isAfter(now) && charge.settlesAt.isBefore(charge.expiresAt)) {
      await settle(q, charge, now, userId: userId);
    } else if (!charge.expiresAt.isAfter(now)) {
      await finish(q, charge, now, status: 'expired', attemptStatus: 'expired', reason: expiredReason);
    }
  }

  /// A resposta do banco: pago (pedido `placed`, carrinho sem as linhas do pedido), recusado ou
  /// aprovado e estornado (o "sempre estorna" da 007; o Pix aparece como `declined`).
  static Future<void> settle(QueryFn q, PixCharge charge, DateTime now, {required String userId}) async {
    switch (charge.outcome) {
      case 'paid':
        await finish(q, charge, now, status: 'paid', attemptStatus: 'approved', reason: null, orderStatus: 'placed');
        await NotificationService.emit(q, charge.orderId, 'order_confirmed', now); // 020
        await q('DELETE FROM cart_lines WHERE user_id = @user AND id = ANY(@ids)',
            {'user': userId, 'ids': TypedValue(Type.textArray, charge.cartLineIds)});
      case 'refunded':
        await finish(q, charge, now,
            status: 'declined', attemptStatus: 'refunded', reason: OrderRoutes.refundedReason);
        await q('''
          INSERT INTO refunds (attempt_id, amount, reason, created_at)
          SELECT id, amount, 'confirmation_failed', @now FROM payment_attempts WHERE id = @id
          ON CONFLICT (attempt_id) DO NOTHING''', {'id': charge.attemptId, 'now': now});
        await NotificationService.emitForAttempt(q, charge.attemptId, 'payment_refunded', now); // 020
      default:
        await finish(q, charge, now,
            status: 'declined', attemptStatus: 'declined', reason: SimulatedPaymentGateway.declinedReason);
    }
  }

  /// Encerra a cobrança, a tentativa e (se ainda esperando) o pedido.
  static Future<void> finish(
    QueryFn q,
    PixCharge charge,
    DateTime now, {
    required String status,
    required String attemptStatus,
    required String? reason,
    String orderStatus = 'not_paid',
  }) async {
    await q('UPDATE pix_charges SET status = @status, finished_at = @now WHERE id = @id',
        {'status': status, 'now': now, 'id': charge.id});
    await q('''
      UPDATE payment_attempts SET status = @status, reason = @reason, decided_at = @now
       WHERE id = @id AND status = 'pending' ''', {'status': attemptStatus, 'reason': reason, 'now': now, 'id': charge.attemptId});
    await q("UPDATE orders SET status = @status WHERE id = @id AND status = 'awaiting_payment'",
        {'status': orderStatus, 'id': charge.orderId});
    // 022-A (R6): pago consome o cupom; recusado, estornado, expirado ou cancelado libera.
    orderStatus == 'placed' ? await CouponService.consume(q, charge.orderId, now) : await CouponService.release(q, charge.orderId);
    charge.row['status'] = status;
  }

  /// 020 (015 T026): aviso "Seu Pix expira em 2 minutos", uma vez por cobrança, só se ainda
  /// aguardando. Devolve se avisou.
  static Future<bool> notifyExpiring(QueryFn q, PixCharge charge, DateTime now) async {
    if (charge.status != 'awaiting') return false;
    final r = await q('''
      UPDATE pix_charges SET expiring_notified_at = @now
       WHERE id = @id AND status = 'awaiting' AND expiring_notified_at IS NULL RETURNING id''', {'id': charge.id, 'now': now});
    if (r.isEmpty) return false;
    await NotificationService.emit(q, charge.orderId, 'pix_expiring', now);
    return true;
  }

  /// `Cart.pendingPayment` (US3): o Pix valendo da conta, ou `null`.
  static Future<Map<String, Object?>?> pendingPayment(QueryFn q, String userId, DateTime now) async {
    final r = await q('''
      SELECT pc.order_id, pc.expires_at FROM pix_charges pc JOIN orders o ON o.id = pc.order_id
       WHERE o.user_id = @user AND pc.status = 'awaiting' AND pc.expires_at > @now
       ORDER BY pc.created_at DESC LIMIT 1''', {'user': userId, 'now': now});
    if (r.isEmpty) return null;
    return {'orderId': r.first[0], 'method': 'pix', 'expiresAt': utc(r.first[1] as DateTime)};
  }

  /// Cobrança mais recente do pedido no formato do contrato (só lê), ou `null`.
  static Future<Map<String, Object?>?> latestJson(QueryFn q, String orderId, DateTime now) async {
    final r = await q('''
      SELECT $_columns FROM pix_charges WHERE order_id = @order
       ORDER BY created_at DESC, length(id) DESC, id DESC LIMIT 1''', {'order': orderId});
    return r.isEmpty ? null : toJson(r.first.toColumnMap(), now);
  }

  static Map<String, Object?> toJson(Map<String, dynamic> row, DateTime now) {
    final expires = row['expires_at'] as DateTime;
    final status = row['status'] as String;
    final left = expires.difference(now).inMilliseconds;
    return {
      'orderId': row['order_id'],
      'status': status,
      'amount': (row['amount'] as int) / 100,
      'code': row['code'],
      'qr': PixQr.matrix(row['code'] as String),
      'expiresAt': utc(expires),
      // O relógio do servidor manda (R4): arredonda para cima e nunca fica negativo.
      'secondsLeft': status == 'awaiting' ? max(0, (left + 999) ~/ 1000) : 0,
      'isDemo': true,
    };
  }
}
