import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/test_db.dart';

/// 006 T031 (feito na onda 9, 009 T010): indicação do dia com Postgres.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('indicação do dia', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));

  test('Ana → Caffe Panna pela categoria do Americano; chance igual à configurada', () async {
    final r = await api.get('/me/recommendation', token: await api.login());
    expect(r.statusCode, 200);
    expect((r.body!['product'] as Map)['id'], 'p_caffe_panna');
    expect((r.body!['reason'], r.body!['relation']), ('your_orders', 'category'));
    expect((r.body!['basedOn'] as Map)['productId'], 'p_americano');
    expect(r.body!['chance'], server.ctx.config.recommendationChance);
  });

  test('Davi (sem pedidos) → o mais pedido, Caffe Mocha', () async {
    final r = await api.get('/me/recommendation', token: await api.login(SeedBase.noAddressEmail));
    expect((r.body!['product'] as Map)['id'], 'p_caffe_mocha');
    expect(r.body!['reason'], 'most_ordered');
  });

  test('café indisponível nunca é indicado', () async {
    await server.ctx.db.query("UPDATE products SET is_available = false, status = 'unavailable' WHERE id = 'p_caffe_panna'");
    for (final email in [SeedBase.demoEmail, SeedBase.noAddressEmail]) {
      final r = await api.get('/me/recommendation', token: await api.login(email));
      if (r.statusCode == 200) {
        final p = r.body!['product'] as Map;
        expect(p['id'], isNot('p_caffe_panna'), reason: email);
        expect(p['id'], isNot('p_iced_latte'), reason: email);
        expect(p['isAvailable'], isTrue, reason: email);
      } else {
        expect(r.statusCode, 204, reason: email);
      }
    }
  });
}
