import 'dart:math';

import 'package:coffee_shop/app/recommendation_lottery.dart';
import 'package:coffee_shop/scenes/home/home_coordinator.dart';
import 'package:coffee_shop/scenes/home/home_server.dart';
import 'package:coffee_shop/scenes/home/home_view_model.dart';
import 'package:coffee_shop/scenes/profile/profile_coordinator.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

class FakeHomeServer implements HomeServer {
  final catalog = [
    testProduct(),
    testProduct(id: 'p_2', name: 'Americano', categoryId: 'americano'),
    testProduct(id: 'p_3', name: 'Iced Latte', isAvailable: false),
  ];
  List<Promotion> promotions = const [Promotion(id: 'p', tag: 'Promo', title: 'Leve 2, pague 1')];
  String? lastCategoryId;
  ApiException? loadError;

  @override
  Future<User> me() async => testUser;

  @override
  Future<HomeData> load() async {
    if (loadError != null) throw loadError!;
    return HomeData(
      user: testUser,
      categories: const [
        ProductCategory(id: 'latte', name: 'Latte'),
        ProductCategory(id: 'americano', name: 'Americano'),
      ],
      promotions: promotions,
      products: catalog,
    );
  }

  Recommendation? nextRecommendation;
  bool recommendationFails = false;
  int recommendationCalls = 0;

  @override
  Future<Recommendation?> recommendation() async {
    recommendationCalls++;
    if (recommendationFails) throw networkDown;
    return nextRecommendation;
  }

  @override
  Future<List<Product>> products({String? categoryId}) async {
    lastCategoryId = categoryId;
    return catalog.where((p) => categoryId == null || p.categoryId == categoryId).toList();
  }

  @override
  Future<void> logout() async {}
}

class FakeHomeCoordinator implements HomeCoordinator {
  final events = <String>[];
  final messages = <AppMessageViewModel>[];

  @override
  void goToLogin() => events.add('login');

  @override
  void sessionExpired() => events.add('session_expired');

  @override
  void goToOrder() => events.add('order');

  @override
  void goToNotifications() => events.add('notifications');

  ProfileExit? profileExit;

  @override
  Future<ProfileExit?> goToProfile() async {
    events.add('profile');
    return profileExit;
  }

  @override
  void goToPromotions(String highlightId) => events.add('promotions:$highlightId');

  @override
  void openCartPanel() => events.add('cart_panel');

  @override
  void goToProductDetail(String productId) => events.add('detail:$productId');

  @override
  void showMessage(AppMessageViewModel message) => messages.add(message);

  /// O que a busca devolve ao fechar (`true` = "Ver catálogo").
  bool searchResult = false;

  @override
  Future<bool> goToSearch({Rect? barRect}) async {
    events.add('search');
    return searchResult;
  }

  RecommendationDialogViewModel? popup;

  @override
  void showRecommendation(RecommendationDialogViewModel Function(VoidCallback close) build) =>
      popup = build(() => events.add('popup_closed'));
}

/// Sorteio fixo para os testes do popup.
class FixedRandom implements Random {
  FixedRandom(this.value);

  final double value;

  @override
  double nextDouble() => value;

  @override
  bool nextBool() => false;

  @override
  int nextInt(int max) => 0;
}

void main() {
  late FakeHomeServer server;
  late FakeHomeCoordinator coordinator;
  late CartStore cart;
  late HomeViewModel vm;

  setUp(() {
    server = FakeHomeServer();
    coordinator = FakeHomeCoordinator();
    cart = CartStore();
    vm = HomeViewModel(
      server: server,
      coordinator: coordinator,
      cartStore: cart,
      favoritesStore: FavoritesStore(),
      themeController: ThemeController(),
    );
  });

  test('carrega dados e monta os cards do Design System', () async {
    await vm.load();

    expect(vm.status, HomeStatus.ready);
    expect(vm.productCards, hasLength(3));
    expect(vm.productCards.first.priceLabel, 'R\$ 14,90');
    expect(vm.categoryTabs.labels, ['Todos', 'Latte', 'Americano']);
    expect(vm.promoBanner?.title, 'Leve 2, pague 1');
    expect(vm.locationLabel, 'Casa');
    expect(vm.contentState, isNull);
  });

  test('022-A: banner abre Promoções com o destaque; sem promoção ativa, sem banner', () async {
    await vm.load();
    vm.promoBanner!.onTap!();
    expect(coordinator.events, contains('promotions:p'));
    server.promotions = const [];
    await vm.load();
    expect(vm.promoBanner, isNull);
  });

  test('produto indisponível tem o botão + desabilitado', () async {
    await vm.load();
    expect(vm.productCards.last.isAddEnabled, isFalse);
  });

  test('sessão expirada: apaga só a sessão e vai ao login; o carrinho fica (004 B5)', () async {
    cart.add(testProduct());
    server.loadError = unauthorized;
    await vm.load();
    expect(coordinator.events, ['session_expired']);
    expect(cart.isEmpty, isFalse);
  });

  test('selecionar categoria recarrega os produtos filtrados', () async {
    await vm.load();
    vm.selectCategory(2);
    await Future<void>.delayed(Duration.zero);

    expect(server.lastCategoryId, 'americano');
    expect(vm.products.map((p) => p.name), ['Americano']);
  });

  test('"+" adiciona à sacola e atualiza o badge', () async {
    await vm.load();
    await vm.addToCart(server.catalog.first);

    expect(cart.count, 1);
    expect(vm.bottomNav.items[CoffeeTab.bag.index].badgeCount, 1);
    expect(vm.bagButton.badgeCount, 1, reason: 'a sacola do topo mostra o mesmo número');
    expect(coordinator.messages.single.kind, AppMessageKind.success);
  });

  test('aba Sacola abre o pedido; sacola do topo abre o painel (007 D-C); card abre o detalhe', () async {
    await vm.load();
    vm.selectTab(CoffeeTab.bag);
    vm.bagButton.onPressed!();
    vm.openProduct(server.catalog.first);
    expect(coordinator.events, ['order', 'cart_panel', 'detail:p_1']);
  });

  // ------------------------------------------------------------ onda 3 (006, 031)

  test('5 abas: Início, Catálogo e Favoritos trocam na mesma tela; filtro abre o catálogo filtrado', () async {
    await vm.load();
    expect(vm.bottomNav.items.map((i) => i.label), ['Início', 'Catálogo', 'Favoritos', 'Sacola', 'Notificações']);

    vm.selectTab(CoffeeTab.catalog);
    expect(vm.tab, CoffeeTab.catalog);
    expect(vm.bottomNav.selectedIndex, CoffeeTab.catalog.index);

    final favorites = vm.favoritesRequest;
    vm.selectTab(CoffeeTab.favorites);
    expect(vm.favoritesRequest, favorites + 1, reason: 'a lista é relida a cada visita');

    vm.selectTab(CoffeeTab.home);
    vm.selectCategory(1);
    final request = vm.catalogRequest;
    vm.openCatalog();
    expect((vm.tab, vm.catalogCategoryId, vm.catalogRequest), (CoffeeTab.catalog, 'latte', request + 1));
    expect(coordinator.events, isEmpty, reason: 'nenhuma tela empilhada');
  });

  test('"Ver catálogo" na busca volta e abre a aba Catálogo com todos', () async {
    await vm.load();
    coordinator.searchResult = true;
    await vm.openSearch();
    expect(coordinator.events, ['search']);
    expect((vm.tab, vm.catalogCategoryId), (CoffeeTab.catalog, null));
  });

  group('indicação do dia (006 R7)', () {
    HomeViewModel withLottery(double drawn, RecommendationLottery lottery) => HomeViewModel(
          server: server,
          coordinator: coordinator,
          cartStore: cart,
          favoritesStore: FavoritesStore(),
          themeController: ThemeController(),
          lottery: lottery..random = FixedRandom(drawn),
        );

    Recommendation rec() => Recommendation(
          product: testProduct(id: 'p_2', name: 'Panna'),
          reason: RecommendationReason.yourOrders,
          basedOnName: 'Americano',
          relation: 'category',
          chance: .25,
        );

    test('abaixo da chance mostra uma vez; "Ver café" abre o detalhe', () async {
      server.nextRecommendation = rec();
      final lottery = RecommendationLottery();
      final home = withLottery(.1, lottery);
      await home.load();
      await pumpEventQueue();
      expect(coordinator.popup?.productName, 'Panna');
      coordinator.popup!.onView!();
      expect(coordinator.events, ['popup_closed', 'detail:p_2']);

      coordinator.popup = null;
      await withLottery(.1, lottery).load();
      await pumpEventQueue();
      expect(coordinator.popup, isNull, reason: 'uma vez por abertura do app');
      expect(server.recommendationCalls, 1);
    });

    test('acima da chance, 204 ou falha: não mostra', () async {
      server.nextRecommendation = rec();
      await withLottery(.9, RecommendationLottery()).load();
      server.nextRecommendation = null;
      await withLottery(.1, RecommendationLottery()).load();
      server.recommendationFails = true;
      await withLottery(.1, RecommendationLottery()).load();
      await pumpEventQueue();
      expect(coordinator.popup, isNull);
    });

    test('Home com erro não pede a indicação', () async {
      server.loadError = serverError;
      await withLottery(.1, RecommendationLottery()).load();
      await pumpEventQueue();
      expect(server.recommendationCalls, 0);
    });
  });
}
