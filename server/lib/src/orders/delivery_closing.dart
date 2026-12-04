/// Encerramento da entrega (016 research R3): regra pura, testada sem banco.
///
/// O cliente nunca vê a divergência (FR-025): ela só vai para a fila interna, e o status do
/// cliente continua `delivered`.
enum ClosingEvent { customer, courierDelivered, courierAbsent, courierRefused, tick }

class ClosingState {
  const ClosingState({required this.status, this.atDoorAt, this.customerAt, this.courierMark, this.courierAt});
  final String status;
  final DateTime? atDoorAt;
  final DateTime? customerAt;
  final String? courierMark;
  final DateTime? courierAt;
}

class Closing {
  const Closing(this.status, {this.closedBy, this.review, this.cancelReason, this.customerAt, this.courierMark});

  final String status;

  /// `both | customer_timeout | courier_timeout | door_timeout | cancelled`; `null` = ainda aberto.
  final String? closedBy;

  /// Entrada na fila de análise (interna).
  final ({String reason, int priority})? review;
  final String? cancelReason;

  /// Valores a gravar (o evento pode registrar a confirmação ou a marcação).
  final DateTime? customerAt;
  final String? courierMark;
}

/// Evento fora do estado permitido (`409 invalid_order_state`).
class InvalidOrderState implements Exception {
  const InvalidOrderState();
}

abstract final class DeliveryClosing {
  static Closing next(ClosingState s, ClosingEvent event, {required DateTime now, required Duration timeout}) {
    switch (event) {
      case ClosingEvent.customer:
        if (s.status != 'at_door' && s.status != 'delivered' && s.status != 'completed') throw const InvalidOrderState();
        if (s.customerAt != null || s.status == 'completed') return _same(s); // idempotente
        if (s.courierMark == 'delivered') return Closing('completed', closedBy: 'both', customerAt: now);
        if (s.courierMark == 'absent') {
          return Closing('delivered', customerAt: now, review: (reason: 'divergence', priority: 1));
        }
        return Closing('delivered', customerAt: now, review: (reason: 'awaiting_confirmation', priority: 3));
      case ClosingEvent.courierDelivered:
        if (!const {'on_the_way', 'at_door', 'delivered'}.contains(s.status)) throw const InvalidOrderState();
        if (s.customerAt != null) return Closing('completed', closedBy: 'both', courierMark: 'delivered');
        return Closing('delivered', courierMark: 'delivered', review: (reason: 'awaiting_confirmation', priority: 3));
      case ClosingEvent.courierAbsent:
        if (!const {'on_the_way', 'at_door', 'delivered'}.contains(s.status)) throw const InvalidOrderState();
        if (s.customerAt != null) {
          return Closing('delivered', courierMark: 'absent', review: (reason: 'divergence', priority: 1));
        }
        // 028 R6: "Cliente ausente" não cancela; vai à revisão do ADM (grupo 2).
        return Closing('at_door', courierMark: 'absent', review: (reason: 'absent', priority: 2));
      case ClosingEvent.courierRefused:
        if (!const {'on_the_way', 'at_door'}.contains(s.status)) throw const InvalidOrderState();
        return Closing('cancelled',
            closedBy: 'cancelled', courierMark: 'refused', cancelReason: 'refused', review: (reason: 'refused', priority: 2));
      case ClosingEvent.tick:
        return _tick(s, now, timeout);
    }
  }

  static Closing _same(ClosingState s) => Closing(s.status);

  static Closing _tick(ClosingState s, DateTime now, Duration timeout) {
    bool after(DateTime? at, [int times = 1]) => at != null && now.isAfter(at.add(timeout * times));
    if (s.status == 'at_door' && s.customerAt == null && s.courierMark == null && after(s.atDoorAt)) {
      // Ninguém confirmou na porta: para o cliente, entregue; conclui depois de outro prazo.
      return after(s.atDoorAt, 2) ? const Closing('completed', closedBy: 'door_timeout') : const Closing('delivered');
    }
    if (s.status == 'delivered') {
      if (s.customerAt != null && s.courierMark == null && after(s.customerAt)) {
        return const Closing('completed', closedBy: 'customer_timeout');
      }
      if (s.courierMark == 'delivered' && s.customerAt == null && after(s.courierAt)) {
        return const Closing('completed', closedBy: 'courier_timeout');
      }
      if (s.customerAt == null && s.courierMark == null && after(s.atDoorAt, 2)) {
        return const Closing('completed', closedBy: 'door_timeout');
      }
    }
    return _same(s);
  }
}
