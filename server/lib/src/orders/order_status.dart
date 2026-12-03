/// Máquina de status da base (001 data-model: OrderStatus — transições).
/// deliver: placed → preparing → on_the_way → delivered; pick_up pula on_the_way.
abstract final class OrderStatusMachine {
  static const order = ['placed', 'preparing', 'on_the_way', 'delivered'];

  /// Minutos estimados iniciais.
  static int initialMinutes({required bool delivery}) => delivery ? 10 : 5;

  /// Próximo status; em `delivered` devolve `delivered` (avanço idempotente).
  static String next(String status, {required bool delivery}) {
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
