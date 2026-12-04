import 'package:coffee_shop/scenes/promotion_products/promotion_products_coordinator.dart';
import 'package:coffee_shop/scenes/promotion_products/promotion_products_server.dart';
import 'package:coffee_shop/scenes/promotion_products/promotion_products_view_model.dart';
import 'package:coffee_shop/scenes/promotions/promotions_coordinator.dart';
import 'package:coffee_shop/scenes/promotions/promotions_server.dart';
import 'package:coffee_shop/scenes/promotions/promotions_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

final _cafe10 = Promotion(
    id: 'promo_cafe10', tag: 'Cupom', title: '10% para o seu café', couponCode: 'CAFE10', endsAt: DateTime.utc(2027));
final _leve2 = Promotion(
    id: 'promo_bogo',
    tag: 'Promo',
    title: 'Leve 2, pague 1',
    couponCode: 'LEVE2',
    hasProducts: true,
    endsAt: DateTime.utc(2027));

class _Server implements PromotionsServer {
  List<Promotion> items = [_cafe10, _leve2];
  final saved = <String>[];

  @override
  Future<List<Promotion>> promotions() async => items;

  @override
  Future<AccountCoupon> save(String code) async {
    saved.add(code);
    return AccountCoupon(code: code, rule: '', expiresAt: DateTime.utc(2027), origin: CouponOrigin.promotion);
  }
}

class _Coordinator implements PromotionsCoordinator, PromotionProductsCoordinator {
  final events = <String>[];

  @override
  void back() => events.add('back');

  @override
  void goToPromotionProducts(Promotion promotion) => events.add('products:${promotion.id}');

  @override
  void goToProductDetail(String productId) => events.add('detail:$productId');

  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');

  @override
  void sessionExpired() => events.add('session_expired');

  @override
  void openCartPanel() => events.add('cart_panel');
}

class _ProductsServer implements PromotionProductsServer {
  @override
  Future<List<Product>> products(String promotionId) async => [testProduct()];
}

/// 022-A T010: Promoções (destaque, "Salvar cupom" → "Salvo", vazio) e os cafés da promoção.
void main() {
  late _Server server;
  late _Coordinator coordinator;

  setUp(() {
    server = _Server();
    coordinator = _Coordinator();
  });

  test('a do banner vem primeiro, em destaque; "Ver cafés" só com participantes', () async {
    final vm = PromotionsViewModel(server: server, coordinator: coordinator, highlightId: 'promo_bogo');
    await vm.load();
    final cards = vm.cards;
    expect(cards.map((c) => c.couponCode), ['LEVE2', 'CAFE10']);
    expect((cards.first.isHighlighted, cards.last.isHighlighted), (true, false));
    expect(cards.last.productsButton, isNull);
    cards.first.productsButton!.onPressed!();
    expect(coordinator.events, ['products:promo_bogo']);
  });

  test('"Salvar cupom" salva uma vez e vira "Salvo"', () async {
    final vm = PromotionsViewModel(server: server, coordinator: coordinator);
    await vm.load();
    await vm.save(vm.promotions.first);
    expect(server.saved, ['CAFE10']);
    expect(vm.cards.first.saveButton.label, 'Salvo');
    await vm.save(vm.promotions.first);
    expect(server.saved, hasLength(1));
    expect(coordinator.events.single, startsWith('message:Cupom CAFE10 salvo'));
  });

  test('sem promoção ativa: "Nenhuma promoção agora" com o café fumegante parado', () async {
    server.items = const [];
    final vm = PromotionsViewModel(server: server, coordinator: coordinator);
    await vm.load();
    final state = vm.contentState!;
    expect(state.title, 'Nenhuma promoção agora. Volte em breve!');
    expect(state.animation, StateAnimationId.coffeeSteaming);
  });

  test('cafés da promoção: dica do cupom, "+" no carrinho e toque nos detalhes', () async {
    final vm = PromotionProductsViewModel(
        server: _ProductsServer(), coordinator: coordinator, promotion: _leve2, cartStore: CartStore());
    await vm.load();
    expect(vm.hint, 'Use o cupom LEVE2 no pagamento.');
    vm.tiles.single.onTap!();
    expect(coordinator.events, ['detail:${testProduct().id}']);
    await vm.addToCart(vm.items.single);
    expect(coordinator.events.last, startsWith('message:'));
  });
}
