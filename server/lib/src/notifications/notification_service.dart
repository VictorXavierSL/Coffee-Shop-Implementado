import '../coupons/coupon_service.dart';
import '../orders/order_routes.dart' show QueryFn;

/// Textos de uma notificação (FR-004), montados só com números do pedido e valores em R$:
/// nenhum texto do cliente entra aqui (R7).
typedef NotificationText = ({String title, String body, String screen});

/// Notificações do cliente (020 R2): criadas **pelo servidor**, na mesma transação do evento.
/// Idempotente por pedido e tipo (índice `notifications_once_idx`), menos `courier_absent_retry`
/// (pode repetir a cada tentativa) e `chat_message` (029).
abstract final class NotificationService {
  static const types = [
    'order_confirmed', 'ready_for_pickup', 'out_for_delivery', 'at_door', 'delivered', 'payment_refunded',
    'order_cancelled', 'courier_absent_retry', 'delivery_cancelled', 'refund_available', 'refund_completed',
    'pix_expiring', 'invoice_issued', 'rate_order', 'chat_message',
  ];

  static String _money(int cents) => 'R\$ ${CouponService.brl(cents)}';

  /// Título, texto e destino de cada tipo. [number] é o número do pedido ("1001").
  static NotificationText text(String type, String number, {int? amountCents, String? cancelReason}) {
    final amount = _money(amountCents ?? 0);
    final p = 'Pedido $number';
    return switch (type) {
      'order_confirmed' => (title: 'Pedido confirmado', body: '$p: pagamento aprovado. Já estamos preparando seu café.', screen: 'order_detail'),
      'ready_for_pickup' => (title: 'Seu pedido está pronto para retirada', body: '$p: é só passar no balcão.', screen: 'order_detail'),
      'out_for_delivery' => (title: 'Seu pedido saiu para entrega', body: '$p: acompanhe o entregador no mapa.', screen: 'order_detail'),
      'at_door' => (title: 'Seu café está na porta!', body: '$p: o entregador chegou.', screen: 'order_detail'),
      'delivered' => (title: 'Pedido entregue. Bom café!', body: '$p concluído.', screen: 'order_detail'),
      'payment_refunded' => (title: 'O valor de $amount foi estornado', body: '$p: o pagamento não foi concluído e o valor voltou para você.', screen: 'order_detail'),
      'order_cancelled' => (title: 'Pedido cancelado', body: '$p cancelado por você.', screen: 'order_detail'),
      'courier_absent_retry' => (title: 'O entregador não encontrou você. Ele vai tentar de novo em breve.', body: '$p.', screen: 'order_detail'),
      'delivery_cancelled' => (
          title: cancelReason == 'refused' ? 'Pedido recusado' : 'Não encontramos você no endereço. O pedido foi cancelado.',
          body: '$p: o reembolso aparece no detalhamento.',
          screen: 'order_detail'
        ),
      'refund_available' => (title: 'Reembolso disponível: $amount', body: '$p: toque para solicitar.', screen: 'order_detail'),
      'refund_completed' => (title: 'Reembolso concluído: $amount', body: '$p: o valor foi devolvido.', screen: 'order_detail'),
      'pix_expiring' => (title: 'Seu Pix expira em 2 minutos', body: '$p: pague antes que o código vença.', screen: 'pix'),
      'invoice_issued' => (title: 'Nota fiscal disponível (demonstração)', body: '$p: baixe o PDF ou o XML no detalhamento.', screen: 'order_detail'),
      'rate_order' => (title: 'Conte como foi seu pedido', body: '$p: avalie o pedido e os cafés.', screen: 'order_rating'),
      'chat_message' => (title: 'Nova mensagem do entregador', body: '$p.', screen: 'chat'),
      _ => throw ArgumentError.value(type, 'type'),
    };
  }

  /// Cria a notificação do pedido [orderId] para o dono dele (no mesmo `q` da transação do
  /// evento). Repetir o mesmo evento não cria outra.
  static Future<void> emit(QueryFn q, String orderId, String type, DateTime now, {int? amountCents}) async {
    final r = await q('SELECT user_id, cancel_reason FROM orders WHERE id = @id', {'id': orderId});
    if (r.isEmpty) return;
    final number = orderId.startsWith('ord_') ? orderId.substring(4) : orderId;
    final t = text(type, number, amountCents: amountCents, cancelReason: r.first[1] as String?);
    await q('''
      WITH s AS (SELECT nextval('notification_seq') AS n)
      INSERT INTO notifications (id, seq, user_id, type, order_id, title, body, link_screen, created_at)
      SELECT 'ntf_' || s.n, s.n, @user, @type, @order, @title, @body, @screen, @now FROM s
      ON CONFLICT DO NOTHING''', {
      'user': r.first[0],
      'type': type,
      'order': orderId,
      'title': t.title,
      'body': t.body,
      'screen': t.screen,
      'now': now,
    });
  }

  /// Notificação a partir da tentativa de pagamento (reembolsos guardam só o `attempt_id`).
  static Future<void> emitForAttempt(QueryFn q, String attemptId, String type, DateTime now) async {
    final r = await q('''
      SELECT pa.order_id, (rf.amount * 100)::int FROM payment_attempts pa
        LEFT JOIN refunds rf ON rf.attempt_id = pa.id WHERE pa.id = @a''', {'a': attemptId});
    if (r.isEmpty) return;
    await emit(q, r.first[0] as String, type, now, amountCents: r.first[1] as int?);
  }

  /// Avisos que a mudança de status (avanço de demonstração ou encerramento da 016) gera para o
  /// cliente. Só status que o cliente vê: a marcação escondida do entregador não passa por aqui.
  static Future<void> onStatus(QueryFn q, String orderId, String before, String after, DateTime now) async {
    if (before == after) return;
    switch (after) {
      case 'ready_for_pickup':
        await emit(q, orderId, 'ready_for_pickup', now);
      case 'on_the_way':
        await emit(q, orderId, 'out_for_delivery', now);
      case 'at_door':
        await emit(q, orderId, 'at_door', now);
      case 'delivered' || 'completed' || 'picked_up':
        if (const {'delivered', 'completed', 'picked_up'}.contains(before)) return;
        await emit(q, orderId, 'delivered', now);
        await emit(q, orderId, 'rate_order', now); // 019: o convite vem logo depois
    }
  }
}
