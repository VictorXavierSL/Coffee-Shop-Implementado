import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/field_rules.dart';
import '../support/test_db.dart';

/// 022 T025 (feito na onda 9, 009 T011), SC-004: 0 usos de cupom acima do limite por conta, mesmo
/// com pedidos simultâneos. Foi este teste que achou o deadlock do `CouponService.consume`
/// (ordem das travas carrinho × carteira), corrigido na onda 9.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('corrida do cupom', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));

  Future<int> usos(String couponId) async => (await server.ctx.db.query(
          "SELECT COALESCE(sum(ac.uses), 0)::int FROM account_coupons ac WHERE ac.user_id = 'u_1' AND ac.coupon_id = @c",
          {'c': couponId}))
      .first[0] as int;

  Future<int> limite(String couponId) async =>
      (await server.ctx.db.query('SELECT uses_per_account FROM coupons WHERE id = @c', {'c': couponId})).first[0] as int;

  for (final metodo in ['credit', 'pix']) {
    test('$metodo: 8 pedidos ao mesmo tempo com o MENOS5 → usos dentro do limite, sem 500', () async {
      final token = await api.login();
      final admin = await api.login(SeedBase.adminEmail);
      await api.post('/me/cart/items', token: token, body: {'productId': 'p_caffe_mocha', 'size': 'M', 'quantity': 2});
      final aplicado = await api.put('/me/cart/coupon', token: token, body: {'code': 'MENOS5'});
      expect(aplicado.statusCode, 200, reason: '${aplicado.body}');
      final corpo = {
        'deliveryType': 'pick_up',
        'paymentMethod': metodo,
        if (metodo == 'credit') 'card': {'savedCardId': 'card_ana', 'cvv': '123'},
      };
      final rs = await Future.wait([
        for (var i = 0; i < 8; i++) api.post('/orders', token: token, body: corpo, headers: {'Idempotency-Key': novaChave()}),
      ]);
      for (final r in rs) {
        expect(r.statusCode, lessThan(500), reason: '${r.body}');
      }
      // No Pix, o banco simulado confirma todos ao mesmo tempo.
      final ids = [for (final r in rs) if (r.statusCode == 201) r.body!['id'] as String];
      final pagos = await Future.wait([for (final id in ids) api.post('/demo/orders/$id/pix/settle', token: admin)]);
      for (final r in pagos) {
        expect(r.statusCode, lessThan(500), reason: '${r.body}');
      }
      expect(await usos('cp_menos5'), lessThanOrEqualTo(await limite('cp_menos5')));
      final comDesconto = await server.ctx.db.query('''
        SELECT count(*)::int FROM orders WHERE user_id = 'u_1' AND coupon_code = 'MENOS5'
           AND status NOT IN ('not_paid', 'awaiting_payment', 'cancelled')''');
      expect(comDesconto.first[0], lessThanOrEqualTo(await limite('cp_menos5')));
    });
  }
}
