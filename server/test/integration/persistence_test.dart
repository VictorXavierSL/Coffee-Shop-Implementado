import 'package:api_contract/api_contract.dart';
import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/test_db.dart';

/// SC-003 e concorrência (002 T018).
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('persistência', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));

  test('o pedido sobrevive a um handler novo (servidor reiniciado)', () async {
    final token = await api.login();
    final created = await api.post('/orders', token: token, body: deliverBody(), headers: {'Idempotency-Key': 'persist_key_0000000001'});
    expect(created.statusCode, 201);
    final id = created.body!['id'] as String;
    expect(id, 'ord_1003', reason: 'a sequência continua depois do histórico do seed');

    // Novo pool e novo handler, mesmo banco.
    final db2 = Database(server.ctx.config);
    final ctx2 = AppContext(
      config: server.ctx.config,
      db: db2,
      hasher: server.ctx.hasher,
      sessions: SessionService(db2, ttl: server.ctx.config.sessionTtl, now: server.clock.call),
      now: server.clock.call,
      log: (_) {},
    );
    final api2 = TestClient(buildHandler(ctx2));
    final again = await api2.get('/orders/$id', token: token);
    expect(again.statusCode, 200);
    expect(again.body!['summary']['total'], 19.9);
    await db2.close();
  });

  test("' OR '1'='1 no login e na busca não muda nada", () async {
    final login = await api.post('/auth/login', body: {'email': "' OR '1'='1@x.co", 'password': "' OR '1'='1"});
    expect(login.statusCode, anyOf(400, 401));
    final token = await api.login();
    final all = await api.get('/products', token: token);
    final injected = await api.get('/products', token: token, query: {'q': "' OR '1'='1"});
    expect((injected.body!['items'] as List), isEmpty);
    expect((all.body!['items'] as List), hasLength(7));
    final wildcard = await api.get('/products', token: token, query: {'q': '%'});
    expect((wildcard.body!['items'] as List), isEmpty, reason: '% é texto comum');
  });

  test('5 logins errados simultâneos bloqueiam (429 na 6ª)', () async {
    final results = await Future.wait([
      for (var i = 0; i < 5; i++) api.post('/auth/login', body: {'email': demoEmail, 'password': 'errada$i'}),
    ]);
    expect(results.map((r) => r.statusCode).where((s) => s == 429), hasLength(1));
    final sixth = await api.post('/auth/login', body: {'email': demoEmail, 'password': demoPassword});
    expect(sixth.statusCode, 429);
  });

  test('dois POST /orders simultâneos com a mesma chave criam um pedido só', () async {
    final token = await api.login();
    final key = {'Idempotency-Key': 'same_key_concurrent_01'};
    final results = await Future.wait([
      api.post('/orders', token: token, body: deliverBody(), headers: key),
      api.post('/orders', token: token, body: deliverBody(), headers: key),
    ]);
    expect(results.map((r) => r.statusCode), everyElement(201));
    expect(results[0].body!['id'], results[1].body!['id']);
    expect(results.where((r) => r.headers['idempotent-replayed'] == 'true'), hasLength(1));
    final count = await server.ctx.db.query("SELECT count(*) FROM orders WHERE user_id = 'u_1' AND status = 'placed'");
    expect(count.first[0], 1);
  });

  test('dois avanços simultâneos avançam uma etapa cada, sem pular', () async {
    final token = await api.login();
    final created = await api.post('/orders', token: token, body: deliverBody(), headers: {'Idempotency-Key': 'advance_key_00000001'});
    final id = created.body!['id'];
    final admin = await api.login(SeedBase.adminEmail); // 024: /demo/* só para ADM
    final results = await Future.wait([
      api.post('/demo/orders/$id/advance', token: admin),
      api.post('/demo/orders/$id/advance', token: admin),
    ]);
    expect(results.map((r) => r.body!['status']).toSet(), {'preparing', 'awaiting_courier'});
  });

  test('método errado numa rota conhecida → 405; rota desconhecida → 404', () async {
    final token = await api.login();
    expect((await api.put('/categories', token: token)).statusCode, 405);
    expect(errorCode(await api.get('/nada')), 'not_found');
  });
}
