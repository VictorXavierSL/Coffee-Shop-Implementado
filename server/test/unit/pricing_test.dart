import 'package:coffee_server/src/orders/order_status.dart';
import 'package:coffee_server/src/orders/pricing.dart';
import 'package:test/test.dart';

void main() {
  final lines = [
    PricedLine(productId: 'p_caffe_mocha', name: 'Caffe Mocha', size: 'M', quantity: 2, unitCents: 1490),
    PricedLine(productId: 'p_americano', name: 'Americano', size: 'S', quantity: 1, unitCents: 790),
  ];

  test('entrega: taxa cheia 7,00, cobrada 5,00, desconto 2,00 com rótulo', () {
    final s = PriceSummary.of(lines, delivery: true, feeOriginalCents: 700, feeCents: 500);
    expect(s.subtotalCents, 3770);
    expect(s.discountCents, 200);
    expect(s.totalCents, 4270);
    expect(s.toJson(), {
      'subtotal': 37.7,
      'deliveryFeeOriginal': 7.0,
      'deliveryFee': 5.0,
      'discount': 2.0,
      'discountLabel': '1 desconto aplicado',
      'total': 42.7,
    });
  });

  test('retirada: taxas zeradas e sem rótulo', () {
    final s = PriceSummary.of(lines, delivery: false, feeOriginalCents: 700, feeCents: 500);
    expect(s.totalCents, 3770);
    expect(s.discountLabel, isNull);
  });

  test('sem dízima: 3 × 0,10 = 0,30 exato', () {
    final s = PriceSummary.of(
        [PricedLine(productId: 'p', name: 'p', size: 'S', quantity: 3, unitCents: 10)],
        delivery: false, feeOriginalCents: 0, feeCents: 0);
    expect(s.toJson()['total'], 0.3);
  });

  test('parseCents', () {
    expect(parseCents('7.00'), 700);
    expect(parseCents('14.9'), 1490);
    expect(parseCents(5), 500);
  });

  group('máquina de status', () {
    test('entrega passa por on_the_way', () {
      var s = 'placed';
      final seen = <String>[];
      for (var i = 0; i < 5; i++) {
        s = OrderStatusMachine.next(s, delivery: true);
        seen.add(s);
      }
      expect(seen, ['preparing', 'awaiting_courier', 'on_the_way', 'at_door', 'at_door']);
    });

    test('retirada: preparing → ready_for_pickup → picked_up (016)', () {
      expect(OrderStatusMachine.next('preparing', delivery: false), 'ready_for_pickup');
      expect(OrderStatusMachine.next('ready_for_pickup', delivery: false), 'picked_up');
      expect(OrderStatusMachine.next('picked_up', delivery: false), 'picked_up');
    });

    test('minutos: 10/5 iniciais, −3 por etapa, mínimo 1, 0 no fim', () {
      expect(OrderStatusMachine.initialMinutes(delivery: true), 10);
      expect(OrderStatusMachine.initialMinutes(delivery: false), 5);
      expect(OrderStatusMachine.nextMinutes(10, 'preparing'), 7);
      expect(OrderStatusMachine.nextMinutes(2, 'on_the_way'), 1);
      expect(OrderStatusMachine.nextMinutes(7, 'at_door'), 0);
    });
  });
}
