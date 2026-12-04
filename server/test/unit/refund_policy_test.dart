import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

/// 016 T007: tabela da 017 FR-006 sobre o valor pago.
void main() {
  test('antes do preparo devolve 100% dos produtos; a taxa de entrega fica', () {
    final r = RefundPolicy.compute(paidProductsCents: 3000, deliveryFeeCents: 500, stage: 'placed', cancellationFeePercent: 10);
    expect((r.amountCents, r.retainedDeliveryCents, r.retainedCancellationCents), (3000, 500, 0));
  });

  test('depois do preparo retém a taxa de cancelamento do pedido', () {
    final r = RefundPolicy.compute(paidProductsCents: 2980, deliveryFeeCents: 500, stage: 'on_the_way', cancellationFeePercent: 10);
    expect((r.amountCents, r.retainedCancellationCents), (2682, 298));
  });

  test('"devolver tudo" inclui a entrega', () {
    final r = RefundPolicy.compute(paidProductsCents: 2980, deliveryFeeCents: 500, stage: 'at_door', cancellationFeePercent: 10, full: true);
    expect((r.amountCents, r.retainedDeliveryCents), (3480, 0));
  });
}
