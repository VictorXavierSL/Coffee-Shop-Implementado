import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/test_db.dart';

/// Restaurar o banco (002 T033).
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('reset', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));

  test('cria dados, restaura e sobra só o seed, em menos de 60 s', () async {
    final token = await api.login();
    await api.post('/orders', token: token, body: deliverBody(), headers: {'Idempotency-Key': 'reset_key_0000000001'});
    final watch = Stopwatch()..start();
    final r = await api.post('/demo/reset', headers: {'X-Demo-Key': TestServer.demoKey});
    expect(r.statusCode, 204);
    expect(watch.elapsed, lessThan(const Duration(seconds: 60)));
    final orders = await server.ctx.db.query('SELECT id FROM orders ORDER BY id');
    expect([for (final o in orders) o[0]],
        ['ord_0901', 'ord_0902', 'ord_0903', 'ord_0904', 'ord_0905', 'ord_0906', 'ord_0951', 'ord_0952', 'ord_0953', 'ord_0961', 'ord_0962', 'ord_1001', 'ord_1002']);
    expect((await api.get('/me', token: token)).statusCode, 401, reason: 'sessões apagadas');
    final next = await api.post('/orders', token: await api.login(), body: deliverBody(), headers: {'Idempotency-Key': 'reset_key_0000000002'});
    expect(next.body!['id'], 'ord_1003');
  });

  test('chave errada, sem chave ou modo desligado → 403 e registro no log', () async {
    expect(errorCode(await api.post('/demo/reset', headers: {'X-Demo-Key': 'errada'})), 'demo_disabled');
    expect(errorCode(await api.post('/demo/reset')), 'demo_disabled');
    final off = TestClient(buildHandler(server.variant(demoMode: false)));
    expect(errorCode(await off.post('/demo/reset', headers: {'X-Demo-Key': TestServer.demoKey})), 'demo_disabled');
    expect(server.logLines.where((l) => l.contains('reset de demonstração recusado')), hasLength(3));
  });
}
