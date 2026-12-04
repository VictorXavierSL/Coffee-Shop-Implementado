import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 016 T008 e T009: modelos da 1.4.0 e etapas da tela.
void main() {
  Order order(String type, String status, {Json? cancellation, Json? delivery}) => Order.fromJson({
        'id': 'ord_1',
        'status': status,
        'deliveryType': type,
        'address': null,
        'paymentMethod': 'credit',
        'items': [
          {'productId': 'p', 'name': 'Caffe Mocha', 'size': 'M', 'quantity': 2, 'unitPrice': 14.9, 'sizeMl': 250, 'customizationSummary': 'Leite de aveia'},
        ],
        'summary': {'subtotal': 29.8, 'deliveryFeeOriginal': 0, 'deliveryFee': 0, 'discount': 0, 'total': 29.8},
        'createdAt': '2026-12-03T10:00:00Z',
        'estimatedMinutes': 5,
        'courier': null,
        if (delivery != null) 'delivery': delivery,
        'cancellation': cancellation,
      });

  List<StageState> states(Order o) => [for (final s in OrderStages.of(o).stages) s.state];

  test('entrega: 5 barras; atual na etapa; encerrado com o rótulo final', () {
    final o = order('deliver', 'awaiting_courier');
    expect(OrderStages.of(o).stages.length, 5);
    expect(states(o), [StageState.full, StageState.full, StageState.current, StageState.empty, StageState.empty]);
    expect(OrderStages.of(order('deliver', 'completed')).finalLabel, 'Pedido entregue');
  });

  test('retirada: 3 barras; retirado', () {
    expect(OrderStages.of(order('pick_up', 'ready_for_pickup')).stages.length, 3);
    expect(OrderStages.of(order('pick_up', 'picked_up')).finalLabel, 'Pedido retirado');
  });

  test('cancelado: motivo no lugar das barras; reembolso lido', () {
    final o = order('deliver', 'cancelled', cancellation: {
      'reason': 'refused',
      'cancelledAt': '2026-12-03T11:00:00Z',
      'refund': {
        'status': 'processing',
        'amount': 26.82,
        'retainedDeliveryFee': 5,
        'retainedCancellationFee': 2.98,
        'method': 'credit',
        'cardLast4': '4242',
      },
    });
    expect(OrderStages.of(o).finalLabel, 'Pedido recusado');
    expect((o.cancellation!.refund!.status, o.cancellation!.refund!.cardLast4), (RefundStatus.processing, '4242'));
  });

  test('item e entrega da 1.4.0; pedido antigo sem os campos novos', () {
    final o = order('deliver', 'at_door', delivery: {
      'atDoorAt': '2026-12-03T10:30:00Z',
      'doorSeen': false,
      'customerConfirmed': false,
      'courierDelivered': false,
      'notice': 'absent_retry',
    });
    expect((o.items.first.sizeMl, o.items.first.customizationSummary), (250, 'Leite de aveia'));
    expect((o.delivery.absentRetry, o.status.isClosed), (true, false));
    expect(order('deliver', 'placed').delivery.customerConfirmed, isFalse);
  });
}
