import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/test_db.dart';

/// 006 T022 (feito na onda 9, 009 T010): favoritos com Postgres.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('favoritos', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));

  List<String> ids(dynamic body) => [for (final p in (body as Map)['items'] as List) (p as Map)['id'] as String];

  test('PUT duas vezes → um item; DELETE duas vezes → 204; sobrevive a outro login', () async {
    final token = await api.login();
    expect((await api.put('/me/favorites/p_flat_white', token: token)).statusCode, anyOf(200, 204));
    expect((await api.put('/me/favorites/p_flat_white', token: token)).statusCode, anyOf(200, 204));
    final outraSessao = await api.login();
    expect(ids((await api.get('/me/favorites', token: outraSessao)).body).where((i) => i == 'p_flat_white'), hasLength(1));
    expect((await api.delete('/me/favorites/p_flat_white', token: token)).statusCode, 204);
    expect((await api.delete('/me/favorites/p_flat_white', token: token)).statusCode, 204);
    expect(ids((await api.get('/me/favorites', token: outraSessao)).body), isNot(contains('p_flat_white')));
  });

  test('a conta B não vê os favoritos da A; inexistente → 404; id malicioso → 400', () async {
    final ana = await api.login();
    await api.put('/me/favorites/p_americano', token: ana);
    final davi = await api.login(SeedBase.noAddressEmail);
    expect(ids((await api.get('/me/favorites', token: davi)).body), isNot(contains('p_americano')));
    final none = await api.put('/me/favorites/p_nao_existe', token: ana);
    expect((none.statusCode, errorCode(none)), (404, 'product_not_found'));
    final bad = await api.put('/me/favorites/${Uri.encodeComponent("' OR '1'='1")}', token: ana);
    expect((bad.statusCode, errorCode(bad)), (400, 'validation_error'));
  });
}
