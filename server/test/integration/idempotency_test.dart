import 'package:api_contract/api_contract.dart';
import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/field_rules.dart';
import '../support/test_db.dart';

/// 007 T037 (feito na onda 9, 009 T011): idempotência, estorno e carrinho concorrente com Postgres.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('idempotência', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));
  late String token;
  setUp(() async => token = await api.login());

  Future<int> contar(String sql) async => (await server.ctx.db.query(sql)).first[0] as int;
  Map<String, dynamic> pedido() => {
        'deliveryType': 'pick_up',
        'paymentMethod': 'credit',
        'card': {'savedCardId': 'card_ana', 'cvv': '123'},
      };
  Future<ContractResponse> fazer(String chave) =>
      api.post('/orders', token: token, body: pedido(), headers: {'Idempotency-Key': chave});

  test('SC-002: 100 reenvios da mesma chave (40 ao mesmo tempo) → um pedido e uma cobrança', () async {
    await api.post('/me/cart/items', token: token, body: {'productId': 'p_americano', 'size': 'M', 'quantity': 1});
    final pedidos = await contar('SELECT count(*) FROM orders');
    final tentativas = await contar('SELECT count(*) FROM payment_attempts');
    final chave = novaChave();
    final primeiro = await fazer(chave);
    expect(primeiro.statusCode, 201);
    final id = primeiro.body!['id'];
    final juntos = await Future.wait([for (var i = 0; i < 40; i++) fazer(chave)]);
    final seguidos = [for (var i = 0; i < 59; i++) await fazer(chave)];
    for (final r in [...juntos, ...seguidos]) {
      expect(r.statusCode, anyOf(200, 201), reason: '${r.body}');
      expect(r.body!['id'], id);
    }
    expect(await contar('SELECT count(*) FROM orders'), pedidos + 1);
    expect(await contar('SELECT count(*) FROM payment_attempts'), tentativas + 1);
  });

  test('SC-003: 100% das aprovações com falha (Caffe Panna) estornam e avisam', () async {
    await api.post('/me/cart/items', token: token, body: {'productId': 'p_caffe_panna', 'size': 'M', 'quantity': 1});
    for (var i = 0; i < 20; i++) {
      final r = await fazer(novaChave());
      expect(r.body!['status'], 'not_paid', reason: 'tentativa $i');
      expect((r.body!['payment'] as Map)['status'], 'refunded', reason: 'tentativa $i');
      expect((r.body!['payment'] as Map)['reason'], isNotEmpty);
    }
    expect(await contar("SELECT count(*) FROM payment_attempts WHERE status = 'refunded'"), greaterThanOrEqualTo(20));
    expect(await contar('SELECT count(*) FROM orders o JOIN order_items i ON i.order_id = o.id '
        "WHERE i.product_id = 'p_caffe_panna' AND o.status NOT IN ('not_paid', 'completed')"), 0);
  });

  test('carrinho concorrente: 20 "adicionar" ao mesmo tempo somam numa linha só', () async {
    final rs = await Future.wait([
      for (var i = 0; i < 20; i++)
        api.post('/me/cart/items', token: token, body: {'productId': 'p_flat_white', 'size': 'L', 'quantity': 1}),
    ]);
    for (final r in rs) {
      expect(r.statusCode, lessThan(500), reason: '${r.body}');
    }
    final linhas = ((await api.get('/me/cart', token: token)).body!['lines'] as List)
        .where((l) => (l as Map)['productId'] == 'p_flat_white' && l['size'] == 'L')
        .toList();
    expect(linhas, hasLength(1));
    final ok = rs.where((r) => r.statusCode < 300).length;
    expect((linhas.single as Map)['quantity'], ok, reason: 'cada "adicionar" aceito soma 1, nenhum se perde');
  });
}
