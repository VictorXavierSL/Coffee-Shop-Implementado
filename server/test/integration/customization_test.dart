import 'package:coffee_server/server.dart';
import 'package:api_contract/api_contract.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/test_db.dart';

/// 023 regra 9 (precisa mexer no banco) e gravação no pedido pago (T018).
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('personalização', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));

  Future<ContractResponse> add(String token, Map<String, Object?> customization) => api.post('/me/cart/items',
      token: token, body: {'productId': 'p_caffe_mocha', 'size': 'M', 'quantity': 1, 'customization': customization});

  test('regra 9: adicional que acabou sai da linha, o preço cai e vem o aviso; linhas iguais se juntam', () async {
    final token = await api.login();
    await add(token, {
      'extras': [
        {'id': 'extra_whipped', 'quantity': 1},
      ],
    });
    await add(token, <String, Object?>{});
    await server.ctx.db.query("UPDATE extras SET is_available = false WHERE id = 'extra_whipped'");
    final cart = await api.get('/me/cart', token: token);
    final lines = (cart.body!['lines'] as List).cast<Map>();
    expect(lines, hasLength(1));
    expect(lines.single['quantity'], 2);
    expect(lines.single['unitPrice'], 14.90);
    final notices = (cart.body!['notices'] as List).cast<Map>();
    expect(notices.single['code'], 'customization_removed');
    expect(notices.single['message'], 'O adicional Chantilly acabou e saiu do seu Caffe Mocha.');
    final again = await api.get('/me/cart', token: token);
    expect(again.body!['notices'], isEmpty);
  });

  test('pedido pago grava a personalização, o resumo e o total dos adicionais', () async {
    final token = await api.login();
    await add(token, {
      'milk': 'milk_oat',
      'extras': [
        {'id': 'extra_shot', 'quantity': 2},
      ],
    });
    final cards = await api.get('/me/cards', token: token);
    final cardId = ((cards.body!['items'] as List).first as Map)['id'];
    final order = await api.post('/orders',
        token: token,
        headers: {'Idempotency-Key': '7f3c2a10-5b4e-4c1d-9a8e-023000000001'},
        body: {
          'deliveryType': 'pick_up',
          'paymentMethod': 'credit',
          'card': {'savedCardId': cardId, 'cvv': '123'},
        });
    expect(order.statusCode, 201, reason: '${order.body}');
    expect((order.body!['summary'] as Map)['total'], 22.90);
    final row = await server.ctx.db.query(
        'SELECT customization, customization_summary, extras_total::text FROM order_items WHERE order_id = @id',
        {'id': order.body!['id']});
    expect((row.first[0] as Map)['milk'], 'milk_oat');
    expect(row.first[1], 'Aveia · +2 doses');
    expect(row.first[2], '8.00');
  });
}
