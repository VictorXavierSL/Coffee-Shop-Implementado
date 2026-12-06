import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/field_rules.dart';
import '../support/test_db.dart';

/// 015 T025 (feito na onda 9, 009 T011): o Pix no último segundo, sem Pix duplicado, e o QR
/// conferido sem decodificador (decisão A-3: o código tem o CRC certo e a matriz é coerente).
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('corrida do Pix', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));

  Future<int> aguardando(String id) async => (await server.ctx.db
          .query("SELECT count(*) FROM pix_charges WHERE order_id = @id AND status = 'awaiting'", {'id': id}))
      .first[0] as int;

  Future<(String, String, Map<String, dynamic>)> pedidoPix() async {
    final token = await api.login();
    await api.post('/me/cart/items', token: token, body: {'productId': 'p_caffe_mocha', 'size': 'M', 'quantity': 1});
    final r = await api.post('/orders',
        token: token, body: {'deliveryType': 'pick_up', 'paymentMethod': 'pix'}, headers: {'Idempotency-Key': novaChave()});
    expect(r.statusCode, 201, reason: '${r.body}');
    final id = r.body!['id'] as String;
    final pix = (await api.get('/orders/$id/pix', token: token)).body!;
    return (token, id, pix);
  }

  test('QR sem decodificador (A-3): CRC16 do BR Code certo e matriz quadrada com os quadrados de posição', () async {
    final (_, _, pix) = await pedidoPix();
    final code = pix['code'] as String;
    expect(code, startsWith('000201'));
    final semCrc = code.substring(0, code.length - 4);
    expect(semCrc, endsWith('6304'));
    expect(code.substring(code.length - 4), BrCode.crc16(semCrc));
    final qr = pix['qr'] as Map;
    final size = qr['size'] as int;
    final rows = (qr['rows'] as List).cast<String>();
    expect(rows, hasLength(size));
    expect(rows.every((r) => r.length == size), isTrue);
    for (final (x, y) in [(0, 0), (size - 7, 0), (0, size - 7)]) {
      expect(rows[y].substring(x, x + 7), '1111111', reason: 'quadrado de posição em ($x, $y)');
    }
  });

  test('último segundo: pagar e vencer ao mesmo tempo → um resultado só, nunca as duas telas', () async {
    final admin = await api.login(SeedBase.adminEmail);
    for (var rodada = 0; rodada < 5; rodada++) {
      final (token, id, pix) = await pedidoPix();
      final vence = DateTime.parse(pix['expiresAt'] as String);
      server.clock.advance(vence.difference(server.ctx.now()));
      final rs = await Future.wait([
        api.post('/demo/orders/$id/pix/settle', token: admin),
        api.get('/orders/$id/pix', token: token),
        api.get('/orders/$id/pix', token: token),
        api.get('/orders/$id', token: token),
      ]);
      for (final r in rs) {
        expect(r.statusCode, lessThan(500), reason: '${r.body}');
      }
      final fim = (await api.get('/orders/$id/pix', token: token)).body!['status'];
      final pedido = (await api.get('/orders/$id', token: token)).body!['status'];
      expect(fim, anyOf('paid', 'expired'), reason: 'rodada $rodada');
      if (fim == 'paid') {
        expect(pedido, 'placed', reason: 'pago → pedido confirmado');
      } else {
        expect(pedido, anyOf('not_paid', 'awaiting_payment'), reason: 'vencido → pedido sem pagamento');
      }
      expect(await aguardando(id), 0);
      server.clock.reset();
    }
  });

  test('SC-004: "Gerar novo Pix" 10 vezes ao mesmo tempo → um Pix ativo só', () async {
    final (token, id, pix) = await pedidoPix();
    server.clock.advance(DateTime.parse(pix['expiresAt'] as String).difference(server.ctx.now()) + const Duration(seconds: 1));
    final rs = await Future.wait([for (var i = 0; i < 10; i++) api.post('/orders/$id/pix/renew', token: token)]);
    for (final r in rs) {
      expect(r.statusCode, lessThan(500), reason: '${r.body}');
    }
    expect(await aguardando(id), 1);
    final pagos = await server.ctx.db.query("SELECT count(*) FROM pix_charges WHERE order_id = @id AND status = 'paid'", {'id': id});
    expect(pagos.first[0], 0);
  });
}
