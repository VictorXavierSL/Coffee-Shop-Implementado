import 'package:core/core.dart';

abstract interface class OrderTrackingServer {
  /// `GET /orders/{id}` — só consulta.
  Future<Order> order(String id);

  /// `POST /demo/orders/{id}/advance` — **Simulado**: avança uma etapa (docs/SIMULACOES.md).
  Future<Order> advanceDemo(String id);
}

class DefaultOrderTrackingServer implements OrderTrackingServer {
  DefaultOrderTrackingServer({required OrderRepository orderRepository})
      : _orders = orderRepository;

  final OrderRepository _orders;

  @override
  Future<Order> order(String id) => _orders.order(id);

  @override
  Future<Order> advanceDemo(String id) => _orders.advanceDemo(id);
}
