import 'package:coffee_shop/scenes/payment_result/payment_result_coordinator.dart';
import 'package:coffee_shop/scenes/payment_result/payment_result_server.dart';
import 'package:coffee_shop/scenes/payment_result/payment_result_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart' as ds;
import 'package:flutter_test/flutter_test.dart';

class _Coordinator implements PaymentResultCoordinator {
  String? exited;

  @override
  void exit(String destination) => exited = destination;
}

Order _order(PaymentStatus status, {String? reason}) => Order(
      id: 'ord_1',
      status: status == PaymentStatus.approved ? OrderStatus.placed : OrderStatus.notPaid,
      deliveryType: DeliveryType.pickUp,
      items: const [],
      summary: const PriceSummary(subtotal: 14.9, deliveryFee: 0, deliveryFeeOriginal: 0, discount: 0, total: 14.9),
      paymentMethod: PaymentMethod.credit,
      createdAt: DateTime(2026),
      estimatedMinutes: 5,
      payment: PaymentInfo(attemptId: 'pay_1', method: PaymentMethod.credit, status: status, reason: reason),
    );

/// Onda 4 (007 US1): textos e botões de cada desfecho (003 US3).
void main() {
  PaymentResultViewModel vm(Order order, _Coordinator c) =>
      PaymentResultViewModel(server: DefaultPaymentResultServer(order), coordinator: c);

  test('aprovado: "Acompanhar pedido" + "Voltar ao cardápio"', () {
    final c = _Coordinator();
    final r = vm(_order(PaymentStatus.approved), c).result;
    expect(r.outcome, ds.PaymentOutcome.approved);
    expect(r.title, 'Compra concluída!');
    expect([r.primary.label, r.secondary.label], ['Acompanhar pedido', 'Voltar ao cardápio']);
    r.onExitTo(r.primary.destination);
    expect(c.exited, ds.PaymentDestination.tracking);
  });

  test('recusado: o motivo do banco, "Tentar outra forma" + "Voltar ao cardápio"', () {
    final r = vm(_order(PaymentStatus.declined, reason: 'Pagamento recusado pelo banco. Tente outra forma de pagamento.'),
            _Coordinator())
        .result;
    expect(r.outcome, ds.PaymentOutcome.declined);
    expect(r.message, 'Pagamento recusado pelo banco. Tente outra forma de pagamento.');
    expect([r.primary.label, r.secondary.label], ['Tentar outra forma', 'Voltar ao cardápio']);
  });

  test('estornado: "Voltar ao carrinho" + "Voltar ao cardápio"', () {
    final r = vm(_order(PaymentStatus.refunded), _Coordinator()).result;
    expect(r.outcome, ds.PaymentOutcome.refunded);
    expect(r.title, 'Não foi possível concluir o pedido. O valor foi estornado.');
    expect([r.primary.label, r.secondary.label], ['Voltar ao carrinho', 'Voltar ao cardápio']);
  });

  test('015 US2: Pix expirado → "Gerar novo Pix" + "Voltar ao carrinho", nada cobrado', () {
    final c = _Coordinator();
    final r = vm(_order(PaymentStatus.expired), c).result;
    expect(r.outcome, ds.PaymentOutcome.declined);
    expect(r.message, 'O Pix expirou. Nenhum valor foi cobrado.');
    expect([r.primary.label, r.secondary.label], ['Gerar novo Pix', 'Voltar ao carrinho']);
    r.onExitTo(r.primary.destination);
    expect(c.exited, ds.PaymentDestination.renewPix);
  });
}
