import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/test_db.dart';

/// 031 T012 (feito na onda 9, 009 T010): busca e catálogo com Postgres.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('busca', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));
  late String token;
  setUp(() async => token = await api.login());

  Future<List<String>> buscar(Map<String, String> q) async {
    final r = await api.get('/catalog/products', token: token, query: q);
    expect(r.statusCode, 200, reason: '$q ${r.body}');
    return [for (final p in r.body!['items'] as List) (p as Map)['id'] as String];
  }

  test('a tabela do data-model (seed), na ordem', () async {
    expect(await buscar({'q': 'mocha'}), ['p_mocha_fusi', 'p_caffe_mocha']);
    expect(await buscar({'q': 'latte'}), ['p_iced_latte', 'p_caffe_mocha']);
    expect(await buscar({'q': 'cafe'}), ['p_americano']);
    expect(await buscar({'q': 'cerrado'}), ['p_caffe_mocha']);
    expect(await buscar({'q': 'minas'}), ['p_flat_white', 'p_iced_latte']);
    expect(await buscar({'q': 'zzz'}), isEmpty);
    // `%` sozinho tem 1 caractere (400 pelo tamanho); repetido, continua sendo texto comum.
    expect(await buscar({'q': '%%'}), isEmpty);
  });

  test('"Café" com acento e maiúscula é igual a "cafe"', () async {
    expect(await buscar({'q': 'Café'}), await buscar({'q': 'cafe'}));
    expect(await buscar({'q': 'CAFÉ'}), await buscar({'q': 'cafe'}));
  });

  test('"leite": todos pela descrição, paginados sem repetir', () async {
    const ordem = ['p_caffe_mocha', 'p_caramel_machiato', 'p_flat_white', 'p_mocha_fusi', 'p_americano', 'p_iced_latte'];
    final todos = <String>[];
    int? offset = 0;
    while (offset != null) {
      final r = await api.get('/catalog/products', token: token, query: {'q': 'leite', 'limit': '4', 'offset': '$offset'});
      todos.addAll([for (final p in r.body!['items'] as List) (p as Map)['id'] as String]);
      offset = r.body!['nextOffset'] as int?;
    }
    expect(todos, ordem);
  });

  test('mais pedidos com o Caffe Mocha primeiro', () async {
    final r = await api.get('/catalog/popular', token: token);
    expect([for (final p in r.body!['items'] as List) (p as Map)['id']].first, 'p_caffe_mocha');
  });

  test('q de 1 e de 51 caracteres → 400', () async {
    for (final q in ['a', 'a' * 51]) {
      final r = await api.get('/catalog/products', token: token, query: {'q': q});
      expect((r.statusCode, errorCode(r)), (400, 'validation_error'), reason: '${q.length} caracteres');
    }
  });
}
