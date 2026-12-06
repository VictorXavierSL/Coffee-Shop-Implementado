import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

import '../support/client.dart';
import '../support/test_db.dart';

/// 006 T015 (feito na onda 9, 009 T010): avaliações dos cafés com Postgres.
Future<void> main() async {
  final server = await TestServer.open();
  if (server == null) {
    test('avaliações', () {}, skip: TestServer.skipReason);
    return;
  }
  tearDownAll(server.close);
  setUp(server.reset);
  final api = TestClient(buildHandler(server.ctx));

  test('média e total batem com a lista, sem id de autor e com nome "Carla M."', () async {
    final token = await api.login();
    final r = await api.get('/products/p_caffe_mocha/reviews', token: token, query: {'limit': '20'});
    expect(r.statusCode, 200);
    final items = (r.body!['items'] as List).cast<Map<String, dynamic>>();
    expect(r.body!['total'], items.length);
    final media = items.map((i) => i['rating'] as int).reduce((a, b) => a + b) / items.length;
    expect(r.body!['average'], closeTo(media, 0.05));
    for (final i in items) {
      expect(i.keys, isNot(contains('userId')));
      expect(i.keys, isNot(contains('authorId')));
      expect(i['authorName'] as String, matches(RegExp(r'^\S+( \p{Lu}\.)?$', unicode: true)));
    }
  });

  test('paginação sem repetir; Iced Latte sem avaliações; erros 400 e 404', () async {
    final token = await api.login();
    final p1 = await api.get('/products/p_caffe_mocha/reviews', token: token, query: {'limit': '2'});
    final next = p1.body!['nextOffset'];
    expect(next, 2);
    final p2 = await api.get('/products/p_caffe_mocha/reviews', token: token, query: {'limit': '2', 'offset': '$next'});
    final ids1 = [for (final i in p1.body!['items'] as List) (i as Map)['id']];
    final ids2 = [for (final i in p2.body!['items'] as List) (i as Map)['id']];
    expect(ids1.toSet().intersection(ids2.toSet()), isEmpty);

    final iced = await api.get('/products/p_iced_latte/reviews', token: token);
    expect(iced.body!['total'], 0);
    expect(iced.body!['items'], isEmpty);

    for (final q in [{'limit': '0'}, {'limit': '21'}, {'offset': '-1'}, {'limit': 'x'}]) {
      final r = await api.get('/products/p_caffe_mocha/reviews', token: token, query: q);
      expect((r.statusCode, errorCode(r)), (400, 'validation_error'), reason: '$q');
    }
    final none = await api.get('/products/p_nao_existe/reviews', token: token);
    expect((none.statusCode, errorCode(none)), (404, 'product_not_found'));
  });
}
