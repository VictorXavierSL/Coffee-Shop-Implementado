import '../models/models.dart';

/// Estado de cada barra do detalhamento (016 FR-002).
enum StageState { full, current, empty }

class OrderStage {
  const OrderStage(this.label, this.state);
  final String label;
  final StageState state;
}

/// Etapas do pedido para a tela (pura, testada): 5 na entrega, 3 na retirada; no encerramento,
/// [finalLabel] no lugar das barras.
class OrderStages {
  const OrderStages(this.stages, {this.finalLabel});

  final List<OrderStage> stages;

  /// "Pedido entregue", "Pedido retirado", "Cancelado por você"… (`null` enquanto em andamento).
  final String? finalLabel;

  bool get isFinal => finalLabel != null;

  static const deliveryLabels = ['Pedido confirmado', 'Preparação', 'Aguardando entregador', 'Saiu para entrega', 'Estamos na porta'];
  static const pickUpLabels = ['Pedido confirmado', 'Preparação', 'Pronto para retirada'];

  static OrderStages of(Order order) {
    final delivery = order.deliveryType == DeliveryType.deliver;
    final finalLabel = _final(order, delivery);
    final labels = delivery ? deliveryLabels : pickUpLabels;
    final current = _index(order.status, delivery);
    return OrderStages(
      [
        for (var i = 0; i < labels.length; i++)
          OrderStage(labels[i], finalLabel != null || i < current ? StageState.full : (i == current ? StageState.current : StageState.empty)),
      ],
      finalLabel: finalLabel,
    );
  }

  static int _index(OrderStatus s, bool delivery) => switch (s) {
        OrderStatus.placed || OrderStatus.awaitingPayment => 0,
        OrderStatus.preparing => 1,
        OrderStatus.awaitingCourier || OrderStatus.readyForPickup => 2,
        OrderStatus.onTheWay => 3,
        OrderStatus.atDoor => 4,
        _ => delivery ? 5 : 3,
      };

  static String? _final(Order o, bool delivery) {
    switch (o.status) {
      case OrderStatus.delivered || OrderStatus.completed:
        return delivery ? 'Pedido entregue' : 'Pedido retirado';
      case OrderStatus.pickedUp:
        return 'Pedido retirado';
      case OrderStatus.notPaid:
        return o.payment?.status == PaymentStatus.refunded ? 'Pagamento estornado' : 'Pagamento recusado';
      case OrderStatus.cancelled:
        return switch (o.cancellation?.reason) {
          CancelReason.refused => 'Pedido recusado',
          CancelReason.absent => 'Não encontramos você no endereço. O pedido foi cancelado.',
          _ => 'Cancelado por você',
        };
      case _:
        return null;
    }
  }
}
