import 'package:core/core.dart';

abstract interface class OrderTrackingServer {
  /// `GET /orders/{id}` — só consulta.
  Future<Order> order(String id);

  /// `POST /demo/orders/{id}/advance` — **Simulado**: avança uma etapa (docs/SIMULACOES.md).
  Future<Order> advanceDemo(String id);

  /// `GET /orders/{id}/map` (008) — trajeto, destino e entregador calculados pelo servidor.
  Future<DeliveryMap> map(String id);
}

class DefaultOrderTrackingServer implements OrderTrackingServer {
  DefaultOrderTrackingServer({required OrderRepository orderRepository, required MapRepository mapRepository})
      : _orders = orderRepository,
        _maps = mapRepository;

  final OrderRepository _orders;
  final MapRepository _maps;

  @override
  Future<Order> order(String id) => _orders.order(id);

  @override
  Future<Order> advanceDemo(String id) => _orders.advanceDemo(id);

  @override
  Future<DeliveryMap> map(String id) => _maps.orderMap(id);
}
