import 'package:coffee_server/src/orders/delivery_closing.dart';
import 'package:coffee_server/src/orders/refund_policy.dart';
import 'package:test/test.dart';

/// 016 T006 e T007: encerramento da entrega e valor do reembolso.
void main() {
  final t0 = DateTime.utc(2026, 12, 3, 10);
  const hour = Duration(minutes: 60);
  Closing go(ClosingState s, ClosingEvent e, [Duration after = Duration.zero]) =>
      DeliveryClosing.next(s, e, now: t0.add(after), timeout: hour);

  group('DeliveryClosing (US5)', () {
    test('cliente e depois entregador → concluído uma vez (both)', () {
      final a = go(ClosingState(status: 'at_door', atDoorAt: t0), ClosingEvent.customer);
      expect((a.status, a.closedBy), ('delivered', null));
      final b = go(ClosingState(status: 'delivered', atDoorAt: t0, customerAt: t0), ClosingEvent.courierDelivered);
      expect((b.status, b.closedBy), ('completed', 'both'));
      final again = go(ClosingState(status: 'completed', customerAt: t0, courierMark: 'delivered'), ClosingEvent.customer);
      expect((again.status, again.customerAt), ('completed', null));
    });

    test('entregador primeiro, cliente depois → concluído', () {
      final a = go(ClosingState(status: 'at_door', atDoorAt: t0), ClosingEvent.courierDelivered);
      expect(a.status, 'delivered');
      final b = go(ClosingState(status: 'delivered', courierMark: 'delivered', courierAt: t0), ClosingEvent.customer);
      expect((b.status, b.closedBy), ('completed', 'both'));
    });

    test('ausente sem confirmação → na porta com aviso; ausente depois do cliente → divergência escondida', () {
      final a = go(ClosingState(status: 'at_door', atDoorAt: t0), ClosingEvent.courierAbsent);
      expect((a.status, a.review!.priority), ('at_door', 2));
      final b = go(ClosingState(status: 'delivered', customerAt: t0), ClosingEvent.courierAbsent);
      expect((b.status, b.review!.reason, b.review!.priority), ('delivered', 'divergence', 1));
    });

    test('recusado → cancelado (refused)', () {
      final a = go(ClosingState(status: 'at_door', atDoorAt: t0), ClosingEvent.courierRefused);
      expect((a.status, a.cancelReason, a.closedBy), ('cancelled', 'refused', 'cancelled'));
    });

    test('os três prazos', () {
      expect(go(ClosingState(status: 'delivered', customerAt: t0), ClosingEvent.tick, hour * 1.02).closedBy, 'customer_timeout');
      expect(go(ClosingState(status: 'delivered', courierMark: 'delivered', courierAt: t0), ClosingEvent.tick, hour * 1.02).closedBy,
          'courier_timeout');
      final door = ClosingState(status: 'at_door', atDoorAt: t0);
      expect(go(door, ClosingEvent.tick, const Duration(minutes: 61)).status, 'delivered');
      expect(go(ClosingState(status: 'delivered', atDoorAt: t0), ClosingEvent.tick, const Duration(minutes: 122)).closedBy,
          'door_timeout');
      expect(go(door, ClosingEvent.tick, const Duration(minutes: 30)).status, 'at_door');
    });

    test('"Recebi" fora da porta → InvalidOrderState', () {
      expect(() => go(const ClosingState(status: 'preparing'), ClosingEvent.customer), throwsA(isA<InvalidOrderState>()));
    });
  });

  group('RefundPolicy (017 FR-006)', () {
    test('confirmado: 100% dos produtos; depois do preparo: 90%; taxa retida; tudo no full', () {
      final a = RefundPolicy.compute(paidProductsCents: 2000, deliveryFeeCents: 500, stage: 'placed', cancellationFeePercent: 10);
      expect((a.amountCents, a.retainedDeliveryCents, a.retainedCancellationCents), (2000, 500, 0));
      final b = RefundPolicy.compute(paidProductsCents: 2000, deliveryFeeCents: 500, stage: 'preparing', cancellationFeePercent: 10);
      expect((b.amountCents, b.retainedCancellationCents), (1800, 200));
      final c = RefundPolicy.compute(
          paidProductsCents: 2000, deliveryFeeCents: 500, stage: 'at_door', cancellationFeePercent: 10, full: true);
      expect((c.amountCents, c.retainedDeliveryCents), (2500, 0));
    });
  });
}
