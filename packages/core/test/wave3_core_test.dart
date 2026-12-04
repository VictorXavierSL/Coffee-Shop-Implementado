import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// Onda 3 (006 e 031): normalização da busca, histórico, favoritos e modelos 1.2.0.
void main() {
  group('SearchText.normalize (mesma tabela do servidor)', () {
    const cases = {
      'Café': 'cafe',
      '  CAFÉ   LONGO ': 'cafe longo',
      'ÁÇÉÍÕÜ': 'aceiou',
      'ctrl\u0000\u0007x': 'ctrlx',
      'linha1\r\nlinha2': 'linha1linha2',
      '%_': '%_',
    };
    for (final c in cases.entries) {
      test('"${c.key.replaceAll(RegExp(r'[\x00-\x1F]'), '?')}" → "${c.value}"', () {
        expect(SearchText.normalize(c.key), c.value);
      });
    }

    test('isSearchable: 2 a 50 depois de limpar', () {
      expect(SearchText.isSearchable(' a '), isFalse);
      expect(SearchText.isSearchable('ab'), isTrue);
      expect(SearchText.isSearchable('a' * 50), isTrue);
      expect(SearchText.isSearchable('a' * 51), isFalse);
    });
  });

  group('histórico de buscas', () {
    test('mais nova primeiro, sem repetir pela forma normalizada, no máximo 5', () async {
      final h = MemorySearchHistory();
      for (final t in ['mocha', 'cafe', 'latte', 'Café', 'zzz', 'leite', 'minas']) {
        await h.add(t);
      }
      expect(await h.read(), ['minas', 'leite', 'zzz', 'Café', 'latte']);
      await h.add('   ');
      expect((await h.read()).length, 5);
      await h.clear();
      expect(await h.read(), isEmpty);
    });

    test('guarda texto malicioso literalmente', () async {
      final h = MemorySearchHistory();
      await h.add('<script>alert(1)</script>');
      expect(await h.read(), ['<script>alert(1)</script>']);
    });
  });

  group('FavoritesStore com o servidor (simulador)', () {
    late MockDatabase db;
    late FavoritesRepository repo;

    setUp(() async {
      db = MockDatabase();
      final store = InMemorySessionStore();
      final api = AuthorizedApiClient(inner: MockApiClient(database: db, latency: Duration.zero), sessionStore: store);
      await AuthRepository(api: api, sessionStore: store).login(identifier: 'ana', password: '123456');
      repo = FavoritesRepository(api: api);
    });

    test('carrega, grava otimista e limpa no logout', () async {
      final favorites = FavoritesStore(repository: repo);
      await favorites.load();
      expect(favorites.ids, isEmpty);
      expect(await favorites.toggle('p_flat_white'), isTrue);
      final again = FavoritesStore(repository: repo);
      await again.load();
      expect(again.contains('p_flat_white'), isTrue);
      again.clear();
      expect(again.ids, isEmpty);
    });

    test('falha na gravação volta o coração', () async {
      final favorites = FavoritesStore(repository: repo);
      expect(await favorites.toggle('nao_existe'), isFalse);
      expect(favorites.contains('nao_existe'), isFalse);
    });
  });

  test('Product 1.2.0 com grão, perfil e ml; antigo sem eles continua lendo', () {
    final json = {
      'id': 'p_x',
      'name': 'X',
      'subtitle': 's',
      'description': 'd',
      'categoryId': 'latte',
      'rating': 4,
      'reviewCount': 3,
      'sizes': [
        {'code': 'S', 'price': 9.9, 'ml': 150},
        {'code': 'M', 'price': 12.9, 'ml': 250},
      ],
      'bean': {'id': 'b', 'name': 'Grão', 'origin': 'MG', 'roast': 'torra_nova', 'illustration': 'bag_x'},
      'profile': {'bitterness': 3.5, 'sweetness': 0, 'acidity': null, 'body': 5},
    };
    final p = Product.fromJson(json);
    expect(p.bean!.roast, BeanRoast.medium);
    expect(p.profile!.sweetness, 0);
    expect(p.profile!.acidity, isNull);
    expect(p.sizes.first.ml, 150);
    expect(p.fromPrice, 9.9);
    final old = Product.fromJson({...json}..remove('bean')..remove('profile'));
    expect(old.bean, isNull);
  });
}
