import 'package:coffee_server/src/notifications/notification_service.dart';
import 'package:test/test.dart';

/// 020 FR-004: títulos e destinos de cada tipo, valores em R$, limites do banco (120 e 240).
void main() {
  test('todos os tipos têm título até 120, texto até 240 e destino válido', () {
    for (final type in NotificationService.types) {
      final t = NotificationService.text(type, '1001', amountCents: 123456);
      expect(t.title.length, lessThanOrEqualTo(120), reason: type);
      expect(t.body.length, lessThanOrEqualTo(240), reason: type);
      expect(const {'order_detail', 'pix', 'order_rating', 'chat'}, contains(t.screen), reason: type);
      expect(t.body, contains('1001'), reason: type);
    }
  });

  test('textos da FR-004, com o valor em R\$ e o motivo do cancelamento na entrega', () {
    expect(NotificationService.text('refund_available', '1001', amountCents: 2890).title, 'Reembolso disponível: R\$ 28,90');
    expect(NotificationService.text('payment_refunded', '1001', amountCents: 500).title, 'O valor de R\$ 5,00 foi estornado');
    expect(NotificationService.text('delivery_cancelled', '1', cancelReason: 'refused').title, 'Pedido recusado');
    expect(NotificationService.text('delivery_cancelled', '1', cancelReason: 'absent').title,
        'Não encontramos você no endereço. O pedido foi cancelado.');
    expect(NotificationService.text('pix_expiring', '1').screen, 'pix');
    expect(NotificationService.text('rate_order', '1').screen, 'order_rating');
  });
}
