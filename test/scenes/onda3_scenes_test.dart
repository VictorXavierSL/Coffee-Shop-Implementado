import 'package:coffee_shop/scenes/catalog/catalog_coordinator.dart';
import 'package:coffee_shop/scenes/catalog/catalog_server.dart';
import 'package:coffee_shop/scenes/catalog/catalog_view_model.dart';
import 'package:coffee_shop/scenes/favorites/favorites_coordinator.dart';
import 'package:coffee_shop/scenes/favorites/favorites_server.dart';
import 'package:coffee_shop/scenes/favorites/favorites_view_model.dart';
import 'package:coffee_shop/scenes/product_detail/product_detail_coordinator.dart';
import 'package:coffee_shop/scenes/product_detail/product_detail_server.dart';
import 'package:coffee_shop/scenes/product_detail/product_detail_view_model.dart';
import 'package:coffee_shop/scenes/search/search_coordinator.dart';
import 'package:coffee_shop/scenes/search/search_server.dart';
import 'package:coffee_shop/scenes/search/search_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// Onda 3: testes leves das ViewModels novas (os robustos ficam para a onda 7).

class _Coordinator
    implements ProductDetailCoordinator, SearchCoordinator, CatalogCoordinator, FavoritesCoordinator {
  final events = <String>[];
  final messages = <AppMessageViewModel>[];

  @override
  void back() => events.add('back');
  @override
  void goToOrder() => events.add('order');
  @override
  void goToProductDetail(String productId) => events.add('detail:$productId');
  @override
  void goToCatalog() => events.add('catalog');
  @override
  void openCartPanel() => events.add('cart_panel');
  @override
  void showMessage(AppMessageViewModel message) => messages.add(message);
  @override
  void sessionExpired() => events.add('session_expired');
}

Product _withBean() => const Product(
      id: 'p_1',
      name: 'Caffe Mocha',
      subtitle: 'Leite',
      description: 'Descrição',
      categoryId: 'latte',
      rating: 4.8,
      reviewCount: 4,
      sizes: [
        ProductSize(code: 'P', price: 12, ml: 150),
        ProductSize(code: 'M', price: 14.9, ml: 250),
      ],
      bean: Bean(id: 'b', name: 'Bourbon Amarelo', origin: 'MG', roast: BeanRoast.medium, illustration: 'bag_classic'),
      profile: SensoryProfile(bitterness: 2, sweetness: 3.5, acidity: null, body: 0),
    );

class _DetailServer implements ProductDetailServer {
  bool reviewsFail = false;
  final offsets = <int>[];

  @override
  Future<Product> product(String id) async => _withBean();

  @override
  Future<ReviewPage> reviews(String id, {int offset = 0}) async {
    offsets.add(offset);
    if (reviewsFail) throw serverError;
    return ReviewPage(
      average: 4.8,
      total: 6,
      items: [Review(id: 'r$offset', authorName: 'Carla M.', rating: 5, createdAt: DateTime(2026, 11, 12))],
      nextOffset: offset == 0 ? 5 : null,
    );
  }
}

class _SearchServer implements SearchServer {
  final queries = <String>[];
  final remembered = <String>[];

  @override
  Future<ProductPage> search(String query, {int offset = 0}) async {
    queries.add('$query@$offset');
    if (query == 'zzz') return const ProductPage(items: [], total: 0);
    return ProductPage(items: [testProduct(), testProduct(id: 'p_9', isAvailable: false)], total: 2);
  }

  @override
  Future<List<Product>> popular() async => [testProduct()];
  @override
  Future<List<String>> history() async => List.of(remembered);
  @override
  Future<void> remember(String term) async => remembered.insert(0, term);
  @override
  Future<void> clearHistory() async => remembered.clear();
}

class _CatalogServer implements CatalogServer {
  final calls = <String?>[];

  @override
  Future<List<ProductCategory>> categories() async =>
      const [ProductCategory(id: 'latte', name: 'Latte'), ProductCategory(id: 'cha', name: 'Chá')];

  @override
  Future<ProductPage> page({String? categoryId, int offset = 0}) async {
    calls.add(categoryId);
    if (categoryId == 'cha') return const ProductPage(items: [], total: 0);
    final items = categoryId == null ? [testProduct(), testProduct(id: 'p_2')] : [testProduct()];
    return ProductPage(items: items, total: items.length);
  }
}

class _FavoritesServer implements FavoritesServer {
  @override
  Future<List<Product>> favorites() async => [testProduct(), testProduct(id: 'p_2', name: 'Americano')];
}

class _FailingRepo implements FavoritesRepository {
  @override
  Future<List<Product>> list() async => [];
  @override
  Future<void> add(String productId) async => throw serverError;
  @override
  Future<void> remove(String productId) async => throw serverError;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Coordinator coordinator;

  setUp(() => coordinator = _Coordinator());

  group('detalhe do produto (006)', () {
    test('grão, índices (o nulo some), ml nos tamanhos e avaliações com "Ver mais"', () async {
      final server = _DetailServer();
      final vm = ProductDetailViewModel(
        productId: 'p_1',
        server: server,
        coordinator: coordinator,
        cartStore: CartStore(),
        favoritesStore: FavoritesStore(),
      );
      await vm.load();
      await pumpEventQueue();

      expect(vm.beanCard?.detail, 'Origem: MG · torra média');
      expect(vm.sensoryScales.map((s) => '${s.label} ${s.valueLabel}'), ['Amargor 2,0', 'Doçura 3,5', 'Corpo 0,0']);
      expect(vm.sizeOptions.map((c) => c.caption), ['150 ml', '250 ml']);
      expect(vm.ratingSummary?.countLabel, '6 avaliações');
      expect(vm.reviewTiles.single.dateLabel, '12/11/2026');
      expect(vm.canLoadMoreReviews, isTrue);

      await vm.loadReviews(more: true);
      expect(server.offsets, [0, 5]);
      expect(vm.reviewTiles, hasLength(2));
      expect(vm.canLoadMoreReviews, isFalse);
    });

    test('falha só nas avaliações mantém o detalhe e oferece tentar de novo', () async {
      final server = _DetailServer()..reviewsFail = true;
      final vm = ProductDetailViewModel(
        productId: 'p_1',
        server: server,
        coordinator: coordinator,
        cartStore: CartStore(),
        favoritesStore: FavoritesStore(),
      );
      await vm.load();
      await pumpEventQueue();
      expect(vm.product, isNotNull);
      expect(vm.contentState, isNull);
      expect(vm.reviewsFailed, isTrue);
    });

    test('favorito recusado pelo servidor volta e avisa', () async {
      final store = FavoritesStore(repository: _FailingRepo());
      final vm = ProductDetailViewModel(
        productId: 'p_1',
        server: _DetailServer(),
        coordinator: coordinator,
        cartStore: CartStore(),
        favoritesStore: store,
      );
      await vm.toggleFavorite();
      expect(vm.isFavorite, isFalse);
      expect(coordinator.messages.single.text, 'Não foi possível salvar o favorito.');
    });
  });

  group('busca (031)', () {
    test('espera a digitação, ignora menos de 2 caracteres e guarda no histórico', () async {
      final server = _SearchServer();
      final vm = SearchViewModel(
        server: server,
        coordinator: coordinator,
        cartStore: CartStore(),
        debounce: const Duration(milliseconds: 20),
      );
      await vm.start();
      expect(vm.popularTiles, hasLength(1));

      vm.onChanged('m');
      vm.onChanged('mo');
      vm.onChanged('moc');
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(server.queries, ['moc@0']);
      expect(vm.resultTiles.last.showsAdd, isFalse, reason: 'indisponível sem "+"');
      expect(vm.history, ['moc']);
    });

    test('sem resultado: "Nenhum café encontrado" com "Ver catálogo"', () async {
      final vm = SearchViewModel(server: _SearchServer(), coordinator: coordinator, cartStore: CartStore());
      vm.onSubmitted('zzz');
      await pumpEventQueue();
      expect(vm.emptyState?.title, 'Nenhum café encontrado');
      vm.emptyState!.action!.onPressed!();
      expect(coordinator.events, ['catalog']);
    });
  });

  group('catálogo (031)', () {
    test('abre filtrado, troca de categoria e mostra o vazio com "Ver todos"', () async {
      final server = _CatalogServer();
      final vm = CatalogViewModel(
          server: server, coordinator: coordinator, cartStore: CartStore(), initialCategoryId: 'latte');
      await vm.load();
      expect(vm.selectedCategoryId, 'latte');
      expect(vm.totalLabel, '1 café');

      await vm.selectCategory(2);
      expect(vm.contentState?.title, 'Nenhum café deste tipo no momento');
      vm.contentState!.action!.onPressed!();
      await pumpEventQueue();
      expect(vm.totalLabel, '2 cafés');
      expect(server.calls, ['latte', 'cha', null]);
    });

    test('categoria que sumiu volta a "Todos"', () async {
      final vm = CatalogViewModel(
          server: _CatalogServer(), coordinator: coordinator, cartStore: CartStore(), initialCategoryId: 'velha');
      await vm.load();
      expect(vm.selectedCategoryId, isNull);
    });
  });

  group('favoritos (006)', () {
    test('lista do servidor; desfavoritar tira da lista; vazio com "Ver cardápio"', () async {
      final store = FavoritesStore();
      final vm = FavoritesViewModel(server: _FavoritesServer(), coordinator: coordinator, favoritesStore: store);
      await vm.load();
      expect(vm.tiles.map((t) => t.title), ['Caffe Mocha', 'Americano']);

      await vm.unfavorite(testProduct());
      await vm.unfavorite(testProduct(id: 'p_2'));
      expect(vm.tiles, isEmpty);
      expect(vm.contentState?.title, 'Nenhum favorito');
      vm.contentState!.action!.onPressed!();
      expect(coordinator.events, ['back']);
    });
  });
}
