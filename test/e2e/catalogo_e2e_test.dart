@Tags(['e2e'])
library;

import 'package:flutter_test/flutter_test.dart';

import 'support/passos.dart';
import 'support/servidor.dart';

/// 009 T016 e T017: fluxos do catálogo (006, 031) de ponta a ponta.
void main() {
  group('catálogo', () {
    fluxo('Home → detalhes com grão e índices', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      final lista = await passo('abrir a Home (cardápio)', () => a.catalog.products());
      await passo('o cardápio tem cafés com preço em R\$ por tamanho', () async {
        expect(lista, isNotEmpty);
        expect(lista.first.sizes, hasLength(3));
      });
      await passo('detalhes do Caffe Mocha: grão, índices e ml', () async {
        final p = await a.catalog.product('p_caffe_mocha');
        expect(p.bean, isNotNull);
        expect(p.profile, isNotNull);
        expect(p.sizes.map((s) => s.ml), everyElement(greaterThan(0)));
      });
    });

    fluxo('favoritar e ver de novo depois de sair e entrar (006 SC-003)', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('davi'));
      await passo('favoritar dois cafés', () async {
        await a.favorites.add('p_caffe_mocha');
        await a.favorites.add('p_flat_white');
        await a.favorites.add('p_flat_white'); // repetir não duplica
      });
      await passo('sair e entrar de novo', () async {
        await a.auth.logout();
        a.abrir();
        await a.entrar('davi');
      });
      await passo('a caixa de favoritos mostra os dois', () async {
        final ids = (await a.favorites.list()).map((p) => p.id).toSet();
        expect(ids, containsAll(['p_caffe_mocha', 'p_flat_white']));
        expect(ids, hasLength(2));
      });
    });

    fluxo('avaliações dos cafés', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      await passo('Caffe Mocha tem média e lista que batem', () async {
        final pagina = await a.catalog.reviews('p_caffe_mocha');
        expect(pagina.total, greaterThan(0));
        expect(pagina.average, inInclusiveRange(1, 5));
        expect(pagina.items, isNotEmpty);
      });
      await passo('Iced Latte ainda sem avaliações', () async {
        expect((await a.catalog.reviews('p_iced_latte')).total, 0);
      });
    });

    fluxo('busca → listagem, "nenhum café encontrado" e catálogo por categoria', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      await passo('buscar "mocha"', () async {
        final r = await a.catalog.page(query: 'mocha');
        expect(r.items.map((p) => p.id), contains('p_caffe_mocha'));
      });
      await passo('a busca ignora acento ("Café" = "cafe")', () async {
        final com = await a.catalog.page(query: 'Café');
        final sem = await a.catalog.page(query: 'cafe');
        expect(com.total, sem.total);
      });
      await passo('nada encontrado', () async {
        expect((await a.catalog.page(query: 'xyzzyw')).items, isEmpty);
      });
      await passo('"Ver catálogo" → filtrar por categoria', () async {
        final categorias = await a.catalog.categories();
        expect(categorias, isNotEmpty);
        final r = await a.catalog.page(categoryId: categorias.first.id);
        expect(r.items.every((p) => p.categoryId == categorias.first.id), isTrue);
      });
    });

    fluxo('indicação do dia com a chance fixa da esteira', () async {
      final a = Aparelho();
      await passo('entrar', () => a.entrar('ana'));
      await passo('a chance vem do servidor e está fixada em 0 (FR-004)', () async {
        final r = await a.catalog.recommendation();
        if (r != null) {
          expect(r.chance, 0);
          expect(r.product.isAvailable, isTrue);
        }
      });
    });
  });
}
