import 'package:api_contract/api_contract.dart';
import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/field_rules.dart';
import '../support/test_db.dart';

/// 009 T012: concorrência no pedido com Postgres. Fecha 016 T028 (as duas confirmações), 017 T020
/// (cancelamento e reembolso repetidos) e 020 T022 (notificações).
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('concorrência do pedido', () {}, skip: TestServer.skipReason);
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

  Future<int> um(String sql, [Map<String, Object?> p = const {}]) async =>
      (await server.ctx.db.query(sql, p)).first[0] as int;

  Future<String> pedidoPago() async {
    await api.post('/me/cart/items', token: ana, body: {'productId': 'p_caffe_mocha', 'size': 'M', 'quantity': 1});
    final r = await api.post('/orders', token: ana, headers: {'Idempotency-Key': novaChave()}, body: {
      'deliveryType': 'deliver',
      'paymentMethod': 'credit',
      'address': {'title': 'Casa', 'line': 'Quadra 104 Norte, Palmas-TO'},
      'card': {'savedCardId': 'card_ana', 'cvv': '123'},
    });
    expect(r.body!['status'], 'placed', reason: '${r.body}');
    return r.body!['id'] as String;
  }

  Future<void> ateAPorta(String id) async {
    for (var i = 0; i < 6; i++) {
      final o = await api.post('/demo/orders/$id/advance', token: admin);
      if (o.body!['status'] == 'at_door') return;
    }
    fail('não chegou à porta');
  }

  void sem500(List<ContractResponse> rs) {
    for (final r in rs) {
      expect(r.statusCode, lessThan(500), reason: '${r.body}');
    }
  }

  test('016: "Recebi" do cliente e a confirmação do entregador ao mesmo tempo → concluído uma vez', () async {
    for (var rodada = 0; rodada < 4; rodada++) {
      final id = await pedidoPago();
      await ateAPorta(id);
      final rs = await Future.wait([
        api.post('/orders/$id/received', token: ana),
        api.post('/demo/orders/$id/courier', token: admin, body: {'mark': 'delivered'}),
        api.post('/orders/$id/received', token: ana),
        api.post('/demo/orders/$id/courier', token: admin, body: {'mark': 'delivered'}),
      ]);
      sem500(rs);
      expect((await api.get('/orders/$id', token: ana)).body!['status'], 'completed', reason: 'rodada $rodada');
      expect(await um("SELECT count(*)::int FROM notifications WHERE order_id = @id AND type = 'delivered'", {'id': id}),
          lessThanOrEqualTo(1));
    }
  });

  test('017: cancelar 8 vezes ao mesmo tempo → um cancelamento e um estorno', () async {
    final id = await pedidoPago();
    final rs = await Future.wait([for (var i = 0; i < 8; i++) api.post('/orders/$id/cancel', token: ana)]);
    sem500(rs);
    expect(rs.where((r) => r.statusCode == 200), isNotEmpty);
    expect((await api.get('/orders/$id', token: ana)).body!['status'], 'cancelled');
    expect(await um('SELECT count(*)::int FROM refunds f JOIN payment_attempts a ON a.id = f.attempt_id WHERE a.order_id = @id',
        {'id': id}), 1);
  });

  test('017: "Solicitar reembolso" ao mesmo tempo, com a mesma chave e com chaves diferentes → um pedido de reembolso', () async {
    final id = await pedidoPago();
    await api.post('/orders/$id/cancel', token: ana);
    await api.post('/demo/orders/$id/cancellation/settle', token: admin);
    final chave = novaChave();
    final rs = await Future.wait([
      for (var i = 0; i < 6; i++) api.post('/orders/$id/refund', token: ana, headers: {'Idempotency-Key': chave}),
      for (var i = 0; i < 4; i++) api.post('/orders/$id/refund', token: ana, headers: {'Idempotency-Key': novaChave()}),
    ]);
    sem500(rs);
    expect(await um('SELECT count(*)::int FROM refunds f JOIN payment_attempts a ON a.id = f.attempt_id WHERE a.order_id = @id',
        {'id': id}), 1);
    final status = await server.ctx.db.query(
        'SELECT f.status FROM refunds f JOIN payment_attempts a ON a.id = f.attempt_id WHERE a.order_id = @id', {'id': id});
    expect(status.first[0], anyOf('requested', 'refunded'));
  });

  test('020: avanços e leituras ao mesmo tempo → cada aviso uma vez, contador certo', () async {
    final id = await pedidoPago();
    await api.post('/me/notifications/read-all', token: ana);
    final rs = await Future.wait([
      for (var i = 0; i < 3; i++) api.post('/demo/orders/$id/advance', token: admin),
      for (var i = 0; i < 3; i++) api.post('/me/notifications/read-all', token: ana),
      for (var i = 0; i < 3; i++) api.get('/me/notifications/unread-count', token: ana),
    ]);
    sem500(rs);
    final repetidos = await um('''
      SELECT count(*)::int FROM (SELECT type FROM notifications WHERE order_id = @id GROUP BY type HAVING count(*) > 1) x''',
        {'id': id});
    expect(repetidos, 0);
    final naoLidas = await um("SELECT count(*)::int FROM notifications WHERE user_id = 'u_1' AND read_at IS NULL");
    expect((await api.get('/me/notifications/unread-count', token: ana)).body!['count'], naoLidas);
  });
}
