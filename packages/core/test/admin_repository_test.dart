import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 024: repositório do Painel de ADM contra o simulador (mesmas regras do servidor).
void main() {
  late MockDatabase db;
  late AuthorizedApiClient api;

  Future<AuthorizedApiClient> signIn(String email) async {
    final session = InMemorySessionStore();
    final client = AuthorizedApiClient(
        inner: MockApiClient(database: db, latency: Duration.zero, demoMode: true), sessionStore: session);
    await AuthRepository(api: client, sessionStore: session).login(identifier: email, password: '123456');
    return client;
  }

  setUp(() async {
    db = MockDatabase();
    api = await signIn('admin@coffee.dev');
  });

  test('índices do dia batem com a lista de hoje do seed', () async {
    final repo = AdminRepository(api: api);
    final d = await repo.dashboard();
    final today = await repo.orders();
    expect(d.ordersToday, today.items.length);
    expect(d.ordersToday, 5, reason: 'os 3 de retirada da 024 e os 2 esperando entregador da 028');
    expect(d.openOrders, (await repo.orders(filter: AdminOrderFilter.open)).items.length);
    expect(d.salesToday, closeTo(2 * 14.90 + 9.90 + 12.90 + (2 * 14.90 + 5) + (9.90 + 5), 0.001));
  });

  test('detalhe só de leitura com o cliente e as etapas', () async {
    final o = await AdminRepository(api: api).order('ord_1001');
    expect((o.customerName, o.customerUsername), ('Ana Souza', 'ana'));
    expect(o.order.id, 'ord_1001');
    expect(o.timeline.first.step, 'placed');
  });

  test('avanço pela aba Demonstração entra no registro; filtro por tipo', () async {
    final repo = AdminRepository(api: api);
    final o = await repo.advance('ord_0952');
    expect(o.status, OrderStatus.preparing);
    final page = await repo.audit(type: 'demo');
    expect(page.items.single.action, 'demo.advance');
    expect(page.items.single.targetId, 'ord_0952');
    expect((await repo.audit(type: 'user')).items, isEmpty);
    expect((await repo.demoInfo()).enabled, isTrue);
  });

  test('cliente no painel → 403 forbidden', () async {
    final client = await signIn('ana@coffee.dev');
    await expectLater(AdminRepository(api: client).dashboard(),
        throwsA(isA<ApiException>().having((e) => (e.statusCode, e.code), 'erro', (403, 'forbidden'))));
  });
}
