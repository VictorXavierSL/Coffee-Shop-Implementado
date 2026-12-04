import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/test_db.dart';

/// Provedor "real" falso: conta as chamadas; pode ficar fora do ar.
class _FakeProvider implements MapProvider {
  int calls = 0;
  bool offline = false;

  @override
  bool get simulated => false;

  @override
  Future<MapRoute?> route(GeoPoint from, GeoPoint to) async {
    calls++;
    if (offline) throw const MapUnavailable('fora (teste)');
    return MapRoute(points: [from, GeoPoint(from.lat, to.lng), to], distanceMeters: 2100, durationSeconds: 300);
  }

  @override
  Future<GeoPoint?> geocode(GeoAddress address) async {
    calls++;
    if (offline) throw const MapUnavailable('fora (teste)');
    return const GeoPoint(-10.1789, -48.3276);
  }
}

/// 008 T019 e T020 no servidor: cache do trajeto e plano B sem erro.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('mapa', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final fake = _FakeProvider();
  final api = TestClient(buildHandler(server.variant(mapProvider: fake)));
  setUp(() {
    fake.calls = 0;
    fake.offline = false;
  });

  Future<String> order(String token) async {
    final r = await api.post('/orders', token: token, headers: {'Idempotency-Key': 'k${DateTime.now().microsecondsSinceEpoch}'}, body: {
      'deliveryType': 'deliver',
      'paymentMethod': 'pix',
      'address': {'title': 'Casa', 'line': 'Quadra 104 Norte, Alameda 5, Lote 10, Palmas-TO'},
      'items': [
        {'productId': 'p_caffe_mocha', 'size': 'M', 'quantity': 1},
      ],
    });
    return r.body!['id'] as String;
  }

  test('segunda leitura vem do cache, sem chamar o serviço (SC-005); trajeto real com imagens', () async {
    final token = await api.login();
    final id = await order(token);
    final first = await api.get('/orders/$id/map', token: token);
    expect((first.body!['source'], fake.calls), ('osm', 1));
    expect(first.body!['tileUrl'], contains('{z}'));
    expect(first.body!['attribution'], contains('OpenStreetMap'));
    final second = await api.get('/orders/$id/map', token: token);
    expect((second.body!['source'], fake.calls), ('cache', 1));
    expect((second.body!['route'] as Map)['distanceMeters'], 2100);
  });

  test('serviço fora → 200 com o plano B, sem imagens e fora do cache (o real volta sozinho)', () async {
    final token = await api.login();
    final id = await order(token);
    fake.offline = true;
    final down = await api.get('/orders/$id/map', token: token);
    expect((down.statusCode, down.body!['source'], down.body!['tileUrl']), (200, 'fallback', null));
    fake.offline = false;
    final back = await api.get('/orders/$id/map', token: token);
    expect(back.body!['source'], 'osm');
  });

  test('taxa pela distância: o trajeto guardado vale no carrinho (R\$ 5 até 3 km)', () async {
    final token = await api.login();
    final cart = await api.get('/me/cart', token: token);
    expect((cart.body!['summary'] as Map)['deliveryFee'], 5.0);
  });
}
