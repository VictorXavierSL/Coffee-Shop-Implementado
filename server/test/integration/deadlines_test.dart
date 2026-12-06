import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/field_rules.dart';
import '../support/test_db.dart';

/// 009 T013, decisão A-1: os prazos longos sem esperar e sem relógio de teste no servidor. As
/// datas são recuadas no banco de teste e a varredura de demonstração aplica os prazos. Cada
/// prazo é conferido dos dois lados: um pouco antes (nada muda) e um pouco depois (muda).
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('prazos longos', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));
  late String ana;
  late String admin;
  setUp(() async {
    ana = await api.login();
    admin = await api.login(SeedBase.adminEmail);
  });

  Future<void> varrer() async => expect((await api.post('/demo/deliveries/sweep', token: admin)).statusCode, 200);
  Future<int> um(String sql, [Map<String, Object?> p = const {}]) async =>
      (await server.ctx.db.query(sql, p)).first[0] as int;
  Future<void> sql(String s, [Map<String, Object?> p = const {}]) => server.ctx.db.query(s, p);

  Future<String> naPorta() async {
    await api.post('/me/cart/items', token: ana, body: {'productId': 'p_caffe_mocha', 'size': 'M', 'quantity': 1});
    final r = await api.post('/orders', token: ana, headers: {'Idempotency-Key': novaChave()}, body: {
      'deliveryType': 'deliver',
      'paymentMethod': 'credit',
      'address': {'title': 'Casa', 'line': 'Quadra 104 Norte, Palmas-TO'},
      'card': {'savedCardId': 'card_ana', 'cvv': '123'},
    });
    final id = r.body!['id'] as String;
    for (var i = 0; i < 6; i++) {
      if ((await api.post('/demo/orders/$id/advance', token: admin)).body!['status'] == 'at_door') return id;
    }
    fail('não chegou à porta');
  }

  Future<String> status(String id) async => (await api.get('/orders/$id', token: ana)).body!['status'] as String;

  test('1 h na porta sem ninguém confirmar → entregue; 2 h → concluído (016/028)', () async {
    final id = await naPorta();
    await sql("UPDATE orders SET at_door_at = now() - interval '59 minutes' WHERE id = @id", {'id': id});
    await varrer();
    expect(await status(id), 'at_door', reason: 'antes de 1 h nada muda');
    await sql("UPDATE orders SET at_door_at = now() - interval '61 minutes' WHERE id = @id", {'id': id});
    await varrer();
    expect(await status(id), 'delivered');
    await sql("UPDATE orders SET at_door_at = now() - interval '121 minutes' WHERE id = @id", {'id': id});
    await varrer();
    expect(await status(id), 'completed');
  });

  test('trajeto do GPS apagado 24 h depois da conclusão (028 R3)', () async {
    Future<void> posicao() => sql('INSERT INTO courier_positions (order_id, courier_id, lat, lng, at) '
        "VALUES ('ord_1001', 'u_entregador', -10.18, -48.33, now() - interval '30 hours')");
    await posicao();
    await sql("UPDATE orders SET closed_at = now() - interval '23 hours' WHERE id = 'ord_1001'");
    await varrer();
    expect(await um("SELECT count(*)::int FROM courier_positions WHERE order_id = 'ord_1001'"), 1, reason: '23 h: fica');
    await sql("UPDATE orders SET closed_at = now() - interval '25 hours' WHERE id = 'ord_1001'");
    await varrer();
    expect(await um("SELECT count(*)::int FROM courier_positions WHERE order_id = 'ord_1001'"), 0, reason: '25 h: apagado');
  });

  test('conversa do chat guardada 6 meses depois do encerramento (029 R7)', () async {
    await sql('''
      INSERT INTO chat_messages (id, seq, order_id, sender_id, sender_role, sender_name, body, client_message_id, created_at)
      VALUES ('chm_esteira', 990001, 'ord_1001', 'u_1', 'customer', 'Ana', 'Portão azul', @uuid::uuid, now() - interval '200 days')''',
        {'uuid': novaChave()});
    await sql("UPDATE orders SET closed_at = now() - interval '182 days' WHERE id = 'ord_1001'");
    await varrer();
    expect(await um("SELECT count(*)::int FROM chat_messages WHERE id = 'chm_esteira'"), 1, reason: '182 dias: fica');
    await sql("UPDATE orders SET closed_at = now() - interval '184 days' WHERE id = 'ord_1001'");
    await varrer();
    expect(await um("SELECT count(*)::int FROM chat_messages WHERE id = 'chm_esteira'"), 0, reason: '184 dias: apagada');
  });

  test('cupom usado fica 90 dias no histórico de Meus cupons (022-B)', () async {
    Future<List<String>> historico() async {
      final r = await api.get('/me/coupons', token: ana);
      return [for (final h in (r.body!['history'] as List)) (h as Map)['code'] as String];
    }

    await sql('''
      INSERT INTO account_coupons (user_id, coupon_id, origin, status, uses, used_at, created_at)
      VALUES ('u_1', 'cp_menos5', 'applied', 'used', 1, now() - interval '89 days', now() - interval '100 days')''');
    expect(await historico(), contains('MENOS5'), reason: '89 dias: aparece');
    await sql("UPDATE account_coupons SET used_at = now() - interval '91 days' WHERE user_id = 'u_1' AND coupon_id = 'cp_menos5'");
    expect(await historico(), isNot(contains('MENOS5')), reason: '91 dias: sai');
  });
}
