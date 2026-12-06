import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/field_rules.dart';
import '../support/test_db.dart';

/// 023 T023 (feito na onda 9, 009 T011), SC-001: em todos os cafés do seed, o preço dos detalhes
/// (tamanho + adicional) é o da linha do carrinho e o do pedido.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('preço igual', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));

  test('detalhe = carrinho = pedido, em todo café disponível, nos 3 tamanhos e com um adicional', () async {
    final token = await api.login();
    final lista = ((await api.get('/products', token: token)).body!['items'] as List).cast<Map<String, dynamic>>();
    final disponiveis = lista.where((p) => p['isAvailable'] == true).toList();
    expect(disponiveis.length, greaterThanOrEqualTo(6));
    for (final resumo in disponiveis) {
      final id = resumo['id'] as String;
      final p = (await api.get('/products/$id', token: token)).body!;
      final extras = ((p['customization'] as Map?)?['extras'] as List?)?.cast<Map>() ?? const [];
      final esperado = <String, num>{};
      for (final s in (p['sizes'] as List).cast<Map>()) {
        final code = s['code'] as String;
        final extra = code == 'L' && extras.isNotEmpty ? extras.first : null;
        esperado[code] = (s['price'] as num) + ((extra?['price'] as num?) ?? 0);
        final r = await api.post('/me/cart/items', token: token, body: {
          'productId': id,
          'size': code,
          'quantity': 1,
          if (extra != null) 'customization': {'extras': [{'id': extra['id'], 'quantity': 1}]},
        });
        expect(r.statusCode, anyOf(200, 201), reason: '$id $code: ${r.body}');
      }
      final linhas = ((await api.get('/me/cart', token: token)).body!['lines'] as List).cast<Map>();
      for (final l in linhas) {
        expect(l['unitPrice'], closeTo(esperado[l['size']]!, 0.001), reason: 'carrinho $id ${l['size']}');
      }
      final pedido = await api.post('/orders', token: token,
          body: {'deliveryType': 'pick_up', 'paymentMethod': 'credit', 'card': {'savedCardId': 'card_ana', 'cvv': '123'}},
          headers: {'Idempotency-Key': novaChave()});
      expect(pedido.statusCode, 201, reason: '$id: ${pedido.body}');
      for (final i in (pedido.body!['items'] as List).cast<Map>()) {
        expect(i['unitPrice'], closeTo(esperado[i['size']]!, 0.001), reason: 'pedido $id ${i['size']}');
      }
      // Recusado ou estornado deixa o carrinho: limpa para o próximo café.
      for (final l in ((await api.get('/me/cart', token: token)).body!['lines'] as List).cast<Map>()) {
        await api.delete('/me/cart/items/${l['lineId']}', token: token);
      }
    }
  });
}
