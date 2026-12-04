import 'package:coffee_server/server.dart';
import 'package:coffee_server/src/catalog/recommender.dart';
import 'package:coffee_server/src/catalog/search_text.dart';
import 'package:test/test.dart';

/// Onda 3: testes leves de unidade (os robustos ficam para a onda 7).
void main() {
  group('Recommender.pick (006 R6)', () {
    const products = <RecommenderProduct>[
      (id: 'mocha', categoryId: 'latte', beanId: 'cerrado', available: true, position: 1),
      (id: 'flat', categoryId: 'latte', beanId: 'sul', available: true, position: 2),
      (id: 'panna', categoryId: 'americano', beanId: 'cerrado', available: true, position: 4),
      (id: 'americano', categoryId: 'americano', beanId: 'sul', available: true, position: 6),
      (id: 'iced', categoryId: 'latte', beanId: 'cerrado', available: false, position: 7),
    ];
    const sold = {'mocha': 10, 'americano': 8, 'flat': 5, 'panna': 2};

    RecommenderPick? pick(List<String> recent, {List<RecommenderProduct> from = products}) =>
        Recommender.pick(products: from, recentOrders: recent, everOrdered: recent.toSet(), sold: sold);

    test('sem pedidos: o mais pedido da loja', () {
      expect(pick(const []), (productId: 'mocha', basedOn: null, relation: null));
    });

    test('mesma categoria antes do mesmo grão; ainda não pedido primeiro', () {
      expect(pick(const ['americano']), (productId: 'panna', basedOn: 'americano', relation: 'category'));
      expect(pick(const ['panna', 'americano']), (productId: 'mocha', basedOn: 'panna', relation: 'bean'));
    });

    test('nenhum disponível: nada; mesmos dados, mesma indicação', () {
      expect(pick(const [], from: [for (final p in products) (
        id: p.id, categoryId: p.categoryId, beanId: p.beanId, available: false, position: p.position)]), isNull);
      expect(pick(const ['americano']), pick(const ['americano']));
    });
  });

  test('SearchText.normalize: acento, maiúsculas, espaços e controle', () {
    expect(SearchText.normalize('  Café  LONGO '), 'cafe longo');
    expect(SearchText.normalize('ÁÇÉ\u0001'), 'ace');
    expect(SearchText.isSearchable(' a '), isFalse);
    expect(SearchText.isSearchable('a' * 51), isFalse);
  });

  test('RECOMMENDATION_CHANCE: padrão 0.25 e fora de 0 a 1 cita a variável', () {
    Config read(Map<String, String> env) =>
        Config.fromEnvironment(envFile: 'nao-existe.env', environment: {'DATABASE_PASSWORD': 'x', ...env});
    expect(read({}).recommendationChance, 0.25);
    expect(read({'RECOMMENDATION_CHANCE': '1'}).recommendationChance, 1);
    expect(() => read({'RECOMMENDATION_CHANCE': '1.5'}),
        throwsA(isA<ConfigException>().having((e) => e.message, 'msg', contains('RECOMMENDATION_CHANCE'))));
  });
}
