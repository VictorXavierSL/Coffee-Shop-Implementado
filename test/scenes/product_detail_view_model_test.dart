import 'package:coffee_shop/scenes/product_detail/product_detail_coordinator.dart';
import 'package:coffee_shop/scenes/product_detail/product_detail_server.dart';
import 'package:coffee_shop/scenes/product_detail/product_detail_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

class _Coordinator implements ProductDetailCoordinator {
  final events = <String>[];

  @override
  void back() => events.add('back');

  @override
  void goToOrder() => events.add('order');

  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');

  @override
  void openCartPanel() => events.add('panel');

  @override
  void sessionExpired() => events.add('session_expired');
}

/// 023: detalhes com Açúcar, Leite, Adicionais e Observação contra o simulador (mesmas regras do
/// servidor), para conferir que a prévia de preço é igual à linha do carrinho.
void main() {
  late CartStore cart;
  late ProductDetailServer server;
  late _Coordinator coordinator;

  setUp(() async {
    final session = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: MockApiClient(latency: Duration.zero), sessionStore: session);
    await AuthRepository(api: api, sessionStore: session).login(identifier: 'ana@coffee.dev', password: '123456');
    cart = CartStore(repository: CartRepository(api: api));
    server = DefaultProductDetailServer(catalogRepository: CatalogRepository(api: api));
    coordinator = _Coordinator();
  });

  Future<ProductDetailViewModel> open(String id, {CartLine? editing}) async {
    final vm = ProductDetailViewModel(
      productId: id,
      server: server,
      coordinator: coordinator,
      cartStore: cart,
      favoritesStore: FavoritesStore(),
      editing: editing,
    );
    await vm.load();
    return vm;
  }

  test('padrões Normal e Integral; leite vegetal com "+ R\$ 2,00"; café sem leite não tem Leite', () async {
    final mocha = await open('p_caffe_mocha');
    expect(mocha.sugarOptions.firstWhere((c) => c.isSelected).label, 'Normal');
    expect(mocha.milkOptions.firstWhere((c) => c.isSelected).label, 'Integral');
    expect(mocha.milkOptions.firstWhere((c) => c.label == 'Aveia').caption, '+ R\$ 2,00');
    final americano = await open('p_americano');
    expect(americano.milkOptions, isEmpty);
    expect(americano.extraRows.map((e) => e.name), ['Dose extra de espresso', 'Canela']);
  });

  test('"+" para no limite; prévia = preço do carrinho; troca de tamanho mantém as escolhas', () async {
    final vm = await open('p_caffe_mocha');
    final base = vm.price;
    vm.selectMilk('milk_oat');
    vm.changeExtra('extra_shot', 1);
    vm.changeExtra('extra_shot', 1);
    vm.changeExtra('extra_shot', 1);
    final shot = vm.extraRows.firstWhere((e) => e.name == 'Dose extra de espresso');
    expect((shot.stepper.value, shot.stepper.canIncrement, shot.atLimit), (2, false, true));
    expect(vm.price, closeTo(base + 8, 0.001));
    vm.selectSize('L');
    expect(vm.customization.extras, {'extra_shot': 2});
    final preview = vm.price;
    vm.changeNote('bem quente');
    await vm.buyNow();
    expect(coordinator.events, ['order']);
    final line = cart.lines.single;
    expect(line.unitPrice, preview);
    expect(line.customizationSummary, 'Aveia · +2 doses · Obs.: bem quente');
  });

  test('"Editar" abre com as escolhas da linha e "Salvar alterações" troca a linha e volta', () async {
    final first = await open('p_caffe_mocha');
    first.selectSugar('sugar_less');
    await first.buyNow();
    final line = cart.lines.single;
    final vm = await open('p_caffe_mocha', editing: line);
    expect(vm.buyButton.label, 'Salvar alterações');
    expect(vm.sugarOptions.firstWhere((c) => c.isSelected).label, 'Pouco');
    vm.selectMilk('milk_almond');
    await vm.buyNow();
    expect(coordinator.events.last, 'back');
    expect(cart.lines.single.customizationSummary, 'Amêndoa · Pouco açúcar');
    expect(cart.lines.single.unitPrice, closeTo(line.unitPrice + 2, 0.001));
  });

  test('019: "Só quem comprou" antes; depois de receber, "Avaliar este café" e o selo', () async {
    final session = InMemorySessionStore();
    final mock = MockApiClient(latency: Duration.zero, demoMode: true);
    final api = AuthorizedApiClient(inner: mock, sessionStore: session);
    await AuthRepository(api: api, sessionStore: session).login(identifier: 'ana@coffee.dev', password: '123456');
    final detailServer = DefaultProductDetailServer(catalogRepository: CatalogRepository(api: api));
    final reviewServer = DefaultProductReviewServer(reviewRepository: ReviewRepository(api: api));
    ProductDetailViewModel make() => ProductDetailViewModel(
          productId: 'p_flat_white',
          server: detailServer,
          coordinator: coordinator,
          cartStore: CartStore(repository: CartRepository(api: api)),
          favoritesStore: FavoritesStore(),
          reviewServer: reviewServer,
        );
    final before = make();
    await before.load();
    expect((before.showOnlyBuyers, before.canRateHere), (true, false));
    before.dispose();

    await CartRepository(api: api).add('p_flat_white');
    final orders = OrderRepository(api: api);
    final order = await orders.checkout(
        deliveryType: DeliveryType.pickUp, paymentMethod: PaymentMethod.pix, idempotencyKey: OrderRepository.newIdempotencyKey());
    final admin = await AdminRepository.signInDemo(mock); // 024: demonstração é do ADM
    await admin.settlePix(order.id);
    for (var i = 0; i < 4; i++) {
      await admin.advance(order.id);
    }

    final vm = make();
    await vm.load();
    expect((vm.showOnlyBuyers, vm.canRateHere), (false, true));
    vm.openRating();
    await vm.submitRating();
    expect(vm.ratingForm.errorText, isNotNull); // sem nota
    vm.ratingForm.onRatingChanged!(5);
    vm.ratingForm.onCommentChanged!('Ótimo <b>mesmo</b>');
    await vm.submitRating();
    await vm.loadReviews();
    expect((vm.isRatingOpen, vm.canRateHere, vm.myReview!.rating), (false, false, 5));
    expect(coordinator.events, contains('message:${ProductDetailViewModel.reviewThanks}'));
    final mine = vm.reviewTiles.firstWhere((t) => t.comment == 'Ótimo <b>mesmo</b>');
    expect(mine.verifiedPurchase, isTrue);
    vm.dispose();
  });
}
