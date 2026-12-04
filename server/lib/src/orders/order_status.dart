/// Máquina de status do pedido (016 research R2, contrato 1.4.0).
/// entrega:  placed → preparing → awaiting_courier → on_the_way → at_door (→ delivered → completed
///           pelas confirmações ou prazos, `DeliveryClosing`).
/// retirada: placed → preparing → ready_for_pickup → picked_up.
/// `awaiting_payment`, `not_paid`, `cancelled` e os encerrados ficam fora do avanço.
abstract final class OrderStatusMachine {
  static const deliveryChain = ['placed', 'preparing', 'awaiting_courier', 'on_the_way', 'at_door'];
  static const pickUpChain = ['placed', 'preparing', 'ready_for_pickup', 'picked_up'];
  static const unpaid = ['awaiting_payment', 'not_paid'];

  /// Encerrados para o cliente (não avançam).
  static const closed = ['delivered', 'completed', 'picked_up', 'cancelled'];

  /// Minutos estimados iniciais.
  static int initialMinutes({required bool delivery}) => delivery ? 10 : 5;

  /// Próximo status pelo avanço de demonstração; no fim da cadeia (e fora dela) devolve o mesmo.
  static String next(String status, {required bool delivery}) {
    final chain = delivery ? deliveryChain : pickUpChain;
    final i = chain.indexOf(status);
    if (i < 0 || i == chain.length - 1) return status;
    return chain[i + 1];
  }

  /// Minutos depois de avançar: −3 por etapa, mínimo 1, 0 no fim.
  static int nextMinutes(int minutes, String nextStatus) {
    if (nextStatus == 'at_door' || nextStatus == 'picked_up') return 0;
    final m = minutes - 3;
    return m < 1 ? 1 : m;
  }
}
