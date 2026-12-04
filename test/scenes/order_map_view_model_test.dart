import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:coffee_shop/scenes/order_tracking/order_tracking_coordinator.dart';
import 'package:coffee_shop/scenes/order_tracking/order_tracking_server.dart';
import 'package:coffee_shop/scenes/order_tracking/order_tracking_view_model.dart';

Json _order(String type, String status) => {
      'id': 'ord_1',
      'status': status,
      'deliveryType': type,
      'address': type == 'deliver' ? {'title': 'Casa', 'line': 'Quadra 104 Norte'} : null,
      'paymentMethod': 'pix',
      'items': const [],
      'summary': {'subtotal': 10, 'deliveryFeeOriginal': 0, 'deliveryFee': 0, 'discount': 0, 'total': 10},
      'createdAt': '2026-12-03T10:00:00Z',
      'estimatedMinutes': 10,
      'courier': null,
    };

Json _map(String type, {String source = 'osm', String stage = 'on_the_way'}) => {
      'orderId': 'ord_1',
      'deliveryType': type,
      'store': {'lat': -10.1845, 'lng': -48.3336},
      'destination': type == 'deliver' ? {'lat': -10.1789, 'lng': -48.3276} : null,
      'route': type == 'deliver'
          ? {
              'points': [
                {'lat': -10.1845, 'lng': -48.3336},
                {'lat': -10.1789, 'lng': -48.3336},
                {'lat': -10.1789, 'lng': -48.3276},
              ],
              'distanceMeters': 1200,
              'durationSeconds': 170,
            }
          : null,
      'courier': type == 'deliver' ? {'name': 'Carlos Lima', 'position': {'lat': -10.1800, 'lng': -48.3336}} : null,
      'stage': stage,
      'stageLabel': 'Saiu para entrega',
      'etaMinutes': type == 'deliver' ? 3 : null,
      'source': source,
      'tileUrl': source == 'fallback' ? null : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      'attribution': '© colaboradores do OpenStreetMap',
    };

class _Server implements OrderTrackingServer {
  _Server(this.type, {this.source = 'osm'});
  final String type;
  String source;
  ApiException? mapError;

  @override
  Future<Order> order(String id) async => Order.fromJson(_order(type, 'on_the_way'));

  @override
  Future<Order> advanceDemo(String id) => order(id);

  @override
  Future<DeliveryMap> map(String id) async {
    if (mapError != null) throw mapError!;
    return DeliveryMap.fromJson(_map(type, source: source));
  }
}

class _Coordinator implements OrderTrackingCoordinator {
  @override
  void goToHome() {}
  @override
  void showMessage(AppMessageViewModel message) {}
  @override
  void sessionExpired() {}
}

void main() {
  OrderTrackingViewModel vm(_Server s) => OrderTrackingViewModel(orderId: 'ord_1', server: s, coordinator: _Coordinator());

  test('entrega: mapa real, trajeto, entregador e "1,2 km · 3 min"', () async {
    final v = vm(_Server('deliver'));
    await v.load();
    expect(v.useSimpleMap, isFalse);
    expect(v.routePoints.length, 3);
    expect(v.mapSummary!.detail, '1,2 km · 3 min');
    expect(v.simpleMap.courier, (lat: -10.18, lng: -48.3336));
    v.dispose();
  });

  test('retirada: só a loja, "Retire aqui", sem distância', () async {
    final v = vm(_Server('pick_up', source: 'fallback'));
    await v.load();
    expect((v.simpleMap.storeLabel, v.simpleMap.destination, v.mapSummary!.detail), ('Retire aqui', null, null));
    v.dispose();
  });

  test('plano B: source fallback ou 5 s sem imagens → mapa simplificado; "Tentar de novo" volta ao real', () async {
    final s = _Server('deliver', source: 'fallback');
    final v = vm(s);
    await v.load();
    expect((v.useSimpleMap, v.simpleMap.notice), (true, SimpleMapFactory.fallbackNotice));
    s.source = 'osm';
    await v.loadMap();
    expect(v.useSimpleMap, isFalse);
    v.onTilesTimeout();
    expect(v.useSimpleMap, isTrue);
    expect(v.simpleMap.onRetry, isNotNull);
    await v.retryRealMap();
    expect(v.useSimpleMap, isFalse);
    v.dispose();
  });

  test('erro no mapa nunca vira inter tela: fica o mapa simplificado', () async {
    final s = _Server('deliver')..mapError = const ApiException(statusCode: 503, code: 'server_unavailable', message: 'x');
    final v = vm(s);
    await v.load();
    expect((v.interScreen, v.order != null, v.useSimpleMap), (null, true, true));
    v.dispose();
  });
}
