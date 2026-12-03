/// Máquina de status da base (001 data-model: OrderStatus — transições).
/// deliver: placed → preparing → on_the_way → delivered; pick_up pula on_the_way.
/// 1.3.0 (007): `awaiting_payment` e `not_paid` ficam fora da máquina (o avanço não os muda).
abstract final class OrderStatusMachine {
  static const order = ['placed', 'preparing', 'on_the_way', 'delivered'];
  static const unpaid = ['awaiting_payment', 'not_paid'];

  /// Minutos estimados iniciais.
  static int initialMinutes({required bool delivery}) => delivery ? 10 : 5;

  /// Próximo status; em `delivered` (e nos não pagos) devolve o mesmo (avanço idempotente).
  static String next(String status, {required bool delivery}) {
    if (unpaid.contains(status)) return status;
    final i = order.indexOf(status);
    if (i < 0) throw ArgumentError('status desconhecido: $status');
    if (status == 'delivered') return status;
    final candidate = order[i + 1];
    if (!delivery && candidate == 'on_the_way') return 'delivered';
    return candidate;
  }

  /// Minutos depois de avançar: −3 por etapa, mínimo 1, 0 em `delivered`.
  static int nextMinutes(int minutes, String nextStatus) {
    if (nextStatus == 'delivered') return 0;
    final m = minutes - 3;
    return m < 1 ? 1 : m;
  }
}
