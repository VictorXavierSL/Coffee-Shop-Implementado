import 'package:coffee_shop/scenes/order/order_coordinator.dart';
import 'package:coffee_shop/scenes/order/order_server.dart';
import 'package:coffee_shop/scenes/order/order_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

const anaCard = SavedCard(
  id: 'card_ana',
  brand: CardBrand.visa,
  last4: '4242',
  holderName: 'ANA SOUZA',
  expiryMonth: 12,
  expiryYear: 2030,
);

class FakeOrderServer implements OrderServer {
  final keys = <String>[];
  final sent = <Map<String, Object?>>[];
  var keySeq = 0;
  ApiException? failNext;
  Address? address = testUser.address;
  List<SavedCard> savedCards = const [anaCard];

  /// Resultado do banco para o próximo pedido.
  PaymentStatus outcome = PaymentStatus.approved;

  @override
  Address? get defaultAddress => address;

  bool pointPending = false;

  @override
  bool get addressPointPending => pointPending;

  @override
  Future<List<SavedCard>> cards() async => savedCards;

  @override
  Future<Order> checkout({
    required DeliveryType deliveryType,
    required PaymentMethod paymentMethod,
    required String idempotencyKey,
    required double expectedTotal,
    Address? address,
    String? savedCardId,
    String? cvv,
  }) async {
    keys.add(idempotencyKey);
    sent.add({
      'deliveryType': deliveryType,
      'paymentMethod': paymentMethod,
      'expectedTotal': expectedTotal,
      'savedCardId': savedCardId,
      'cvv': cvv,
      'address': address,
    });
    final fail = failNext;
    failNext = null;
    if (fail != null) throw fail;
    final pix = paymentMethod == PaymentMethod.pix;
    final status = pix ? PaymentStatus.pending : outcome;
    return Order(
      id: 'ord_1',
      status: pix
          ? OrderStatus.awaitingPayment
          : outcome == PaymentStatus.approved
              ? OrderStatus.placed
              : OrderStatus.notPaid,
      deliveryType: deliveryType,
      items: const [],
      summary: const PriceSummary(subtotal: 14.9, deliveryFee: 5, deliveryFeeOriginal: 7, discount: 2, total: 19.9),
      paymentMethod: paymentMethod,
      createdAt: DateTime(2026),
      estimatedMinutes: 10,
      address: address,
      payment: PaymentInfo(
        attemptId: 'pay_1',
        method: paymentMethod,
        status: status,
        reason: status == PaymentStatus.approved || pix ? null : 'Pagamento recusado pelo banco. Tente outra forma de pagamento.',
      ),
    );
  }

  @override
  String newIdempotencyKey() => 'key_${++keySeq}_abcdefghijklmnop';

  // 022-A: carrinho da cena (o servidor devolve o mesmo com o cupom).
  CartStore? store;
  ApiException? couponError;
  final applied = <String>[];
  List<AccountCoupon> walletItems = [AccountCoupon(code: 'BEMVINDO10', rule: '10%', expiresAt: DateTime.utc(2027))];

  static Cart withCoupon(Cart c, {String? code, double amount = 0, List<CartNotice> notices = const []}) => Cart(
        lines: c.lines,
        count: c.count,
        deliveryType: c.deliveryType,
        notices: notices,
        summary: PriceSummary(
          subtotal: c.summary.subtotal,
          deliveryFee: c.summary.deliveryFee,
          deliveryFeeOriginal: c.summary.deliveryFeeOriginal,
          discount: c.summary.discount,
          total: c.summary.subtotal + c.summary.deliveryFee - amount,
          coupon: code == null ? null : AppliedCoupon(code: code, amount: amount, label: 'Desconto ($code)'),
        ),
      );

  @override
  Future<List<AccountCoupon>> wallet() async => walletItems;

  @override
  Future<Cart> applyCoupon(String code, {required DeliveryType deliveryType}) async {
    applied.add(code);
    final fail = couponError;
    couponError = null;
    if (fail != null) throw fail;
    return withCoupon(store!.cart, code: code, amount: 1.49);
  }

  @override
  Future<Cart> removeCoupon({required DeliveryType deliveryType}) async => withCoupon(store!.cart);
}

class FakeOrderCoordinator implements OrderCoordinator {
  final events = <String>[];

  @override
  void openCancellationPolicies() => events.add('policies');

  /// Botão tocado no resultado do pagamento.
  String? destination = PaymentDestination.tracking;

  @override
  void back() => events.add('back');

  @override
  void goToTracking(String orderId) => events.add('tracking:$orderId');

  @override
  void showMessage(AppMessageViewModel message) {
    events.add('message');
    messages.add(message.text);
  }

  final messages = <String>[];

  @override
  void sessionExpired() => events.add('session_expired');

  @override
  Future<String?> showPaymentResult(Order order) async {
    events.add('result:${order.payment?.status.apiValue}');
    return destination;
  }

  @override
  void backToMenu() => events.add('menu');

  @override
  Future<void> openAddressForm() async => events.add('address_form');

  /// Destino devolvido pela tela do Pix (015).
  String? pixDestination = PaymentDestination.tracking;

  @override
  Future<String?> openPix(String orderId) async {
    events.add('pix:$orderId');
    return pixDestination;
  }

  @override
  Future<void> editLine(CartLine line) async => events.add('edit:${line.lineId}');

  /// Cartão devolvido pelo cadastro (011-A).
  SavedCard? newCard;

  @override
  Future<SavedCard?> addCard() async {
    events.add('add_card');
    return newCard;
  }

  // 022-A: folha de cupons e troca.
  bool swap = true;
  CouponSheetViewModel Function()? sheet;

  @override
  Future<void> showCouponSheet(Listenable listenable, CouponSheetViewModel Function() build) async {
    events.add('coupon_sheet');
    sheet = build;
  }

  @override
  void closeCouponSheet() => events.add('close_sheet');

  @override
  Future<bool> confirmCouponSwap(String current, String next) async {
    events.add('swap:$current>$next');
    return swap;
  }
}

void main() {
  late FakeOrderServer server;
  late FakeOrderCoordinator coordinator;
  late CartStore cart;
  late OrderViewModel vm;

  setUp(() {
    server = FakeOrderServer();
    coordinator = FakeOrderCoordinator();
    cart = CartStore()..add(testProduct());
    server.store = cart;
    vm = OrderViewModel(server: server, coordinator: coordinator, cartStore: cart);
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('resumo em R\$ vem do carrinho: 14,90 + entrega 5,00 (de 7,00) = 19,90', () async {
    await vm.start();

    final rows = vm.summaryRows;
    expect(rows[0].value, 'R\$ 14,90');
    expect(rows[1].previousValue, 'R\$ 7,00');
    expect(rows[1].value, 'R\$ 5,00');
    expect(rows[2].value, 'R\$ 19,90');
    expect(vm.orderButton.label, 'Fazer pedido · R\$ 19,90');
    expect(vm.discountTile?.title, '1 desconto aplicado');
  });

  test('trocar para Retirar relê o carrinho sem taxa de entrega', () async {
    await vm.start();
    vm.selectDeliveryType(1);
    await settle();

    expect(cart.cart.deliveryType, DeliveryType.pickUp);
    expect(vm.summaryRows.map((r) => r.label), ['Preço', 'Total']);
  });

  test('017: aviso do cancelamento (entrega × retirada) e link das políticas', () async {
    await vm.start();
    expect(vm.cancellationNotice, startsWith('Se cancelar, a taxa de entrega não é devolvida'));
    expect(vm.cancellationNotice, contains('10%'));
    vm.selectDeliveryType(1);
    await settle();
    expect(vm.cancellationNotice, 'Se cancelar depois que o preparo começar, ficam retidos 10% dos produtos.');
    vm.openCancellationPolicies();
    expect(coordinator.events, contains('policies'));
  });

  test('stepper altera o carrinho; chegar a zero esvazia a sacola', () async {
    await vm.start();
    final id = cart.lines.single.lineId;

    await vm.increment(id);
    expect(cart.count, 2);
    await vm.decrement(id);
    await vm.decrement(id);
    expect(vm.isEmpty, isTrue);
  });

  Future<void> payByCard() async {
    vm.selectPayment(PaymentMethod.credit);
    vm.changeCvv('123');
    await vm.placeOrder();
    await settle();
  }

  test('cartão aprovado: envia o total visto, mostra o resultado e abre o acompanhamento', () async {
    await vm.start();
    await payByCard();

    expect(server.sent.single['paymentMethod'], PaymentMethod.credit);
    expect(server.sent.single['expectedTotal'], 19.9);
    expect(coordinator.events, ['result:approved', 'tracking:ord_1']);
    expect(cart.isEmpty, isTrue);
  });

  test('recusado: o carrinho fica e "Tentar outra forma" continua no pedido', () async {
    server.outcome = PaymentStatus.declined;
    coordinator.destination = PaymentDestination.otherPayment;
    await vm.start();
    await payByCard();

    expect(coordinator.events, ['result:declined']);
    expect(cart.isEmpty, isFalse);
  });

  test('Pix (015): sem o loading de tela inteira, abre a tela do Pix e segue o destino', () async {
    await vm.start();
    await vm.placeOrder();
    await settle();

    expect(server.sent.single['paymentMethod'], PaymentMethod.pix);
    expect(server.sent.single['cvv'], isNull);
    expect(vm.interScreen, isNull, reason: 'a tela do Pix é a própria espera (FR-012)');
    expect(coordinator.events, ['pix:ord_1', 'tracking:ord_1']);
  });

  test('Pix: saiu com ele valendo → fica no pedido; com Pix pendente, "Ver Pix" e pedido bloqueado', () async {
    coordinator.pixDestination = null;
    await vm.start();
    await vm.placeOrder();
    await settle();
    expect(coordinator.events, ['pix:ord_1']);

    cart.apply(Cart(
      lines: cart.lines,
      count: cart.count,
      deliveryType: DeliveryType.deliver,
      summary: cart.cart.summary,
      pendingPayment: PendingPayment(orderId: 'ord_1', expiresAt: DateTime(2026)),
    ));
    expect(vm.hasPendingPix, isTrue);
    expect(vm.canPlace, isFalse);
    expect(vm.orderButton.isEnabled, isFalse);
    vm.viewPix();
    await settle();
    expect(coordinator.events.last, 'pix:ord_1');
  });

  test('Pix: 409 pending_payment → aviso e relê o carrinho', () async {
    await vm.start();
    server.failNext = const ApiException(statusCode: 409, code: 'pending_payment', message: 'Pix pendente.');
    await vm.placeOrder();
    await settle();
    expect(coordinator.events, ['message']);
  });

  test('estornado + "Voltar ao cardápio" volta à Home com o carrinho salvo', () async {
    server.outcome = PaymentStatus.refunded;
    coordinator.destination = PaymentDestination.menu;
    await vm.start();
    await payByCard();

    expect(coordinator.events, ['result:refunded', 'menu']);
    expect(cart.isEmpty, isFalse);
  });

  test('cartão: escolhe o salvo, CVV só com 3 ou 4 dígitos e apagado depois do envio (US3)', () async {
    await vm.start();
    vm.selectPayment(PaymentMethod.credit);
    expect(vm.cardTiles.single.title, 'Visa •••• 4242');
    expect(vm.cardTiles.single.isSelected, isTrue);

    vm.changeCvv('12a');
    await vm.placeOrder();
    expect(vm.cvvError, isNotNull);
    expect(server.sent, isEmpty, reason: 'o erro aparece no campo antes de enviar');

    vm.changeCvv('123');
    expect(vm.cvvError, isNull);
    await vm.placeOrder();
    expect(server.sent.single['savedCardId'], 'card_ana');
    expect(server.sent.single['cvv'], '123');
    expect(vm.cvv, isEmpty);
  });

  test('cartão sem nenhum salvo: aviso e nada enviado', () async {
    server.savedCards = const [];
    await vm.start();
    vm.selectPayment(PaymentMethod.debit);
    vm.changeCvv('123');
    await vm.placeOrder();
    expect(coordinator.events, ['message']);
    expect(server.sent, isEmpty);
  });

  test('total_changed: mostra o aviso e o carrinho novo, e pede a confirmação de novo', () async {
    await vm.start();
    server.failNext = const ApiException(
      statusCode: 409,
      code: 'total_changed',
      message: 'Os valores mudaram.',
      details: {
        'cart': {
          'lines': [
            {
              'lineId': 'cl_9',
              'productId': 'p_caffe_mocha',
              'name': 'Caffe Mocha',
              'imageUrl': null,
              'size': 'M',
              'quantity': 1,
              'unitPrice': 16.9,
              'lineTotal': 16.9,
              'isAvailable': true,
            },
          ],
          'count': 1,
          'deliveryType': 'deliver',
          'summary': {
            'subtotal': 16.9,
            'deliveryFeeOriginal': 7,
            'deliveryFee': 5,
            'discount': 2,
            'discountLabel': '1 desconto aplicado',
            'total': 21.9,
          },
          'notices': [],
        },
      },
    );
    await vm.placeOrder();
    expect(vm.notice, 'Os valores mudaram. Confira o total antes de pagar.');
    expect(vm.summaryRows.last.value, 'R\$ 21,90');
    expect(coordinator.events, isEmpty);

    await vm.placeOrder();
    expect(server.sent.last['expectedTotal'], 21.9);
    expect(server.keys[1], isNot(server.keys[0]), reason: 'nova confirmação é outra tentativa');
  });

  test('014-B: ponto pendente → "Confirme o ponto no mapa", que abre o formulário e volta ao pedido', () async {
    server.pointPending = true;
    vm = OrderViewModel(server: server, coordinator: coordinator, cartStore: cart);
    await vm.start();
    expect(vm.editAddressButton.label, 'Confirme o ponto no mapa');
    server.pointPending = false;
    await vm.editAddress();
    expect(coordinator.events, ['address_form']);
    expect(vm.editAddressButton.label, 'Editar endereço');
  });

  test('sem endereço: "Fazer pedido" desativado; cadastrar abre o formulário e relê', () async {
    server.address = null;
    vm = OrderViewModel(server: server, coordinator: coordinator, cartStore: cart);
    await vm.start();
    expect(vm.canPlace, isFalse);
    expect(vm.orderButton.isEnabled, isFalse);
    expect(vm.editAddressButton.label, 'Cadastrar endereço');

    server.address = testUser.address;
    await vm.editAddress();
    expect(coordinator.events, ['address_form']);
    expect(vm.canPlace, isTrue);

    // Retirada não precisa de endereço.
    server.address = null;
    vm = OrderViewModel(server: server, coordinator: coordinator, cartStore: cart);
    await vm.start();
    vm.selectDeliveryType(1);
    await settle();
    expect(vm.canPlace, isTrue);
  });

  test('repetir o pedido depois de falha usa a mesma chave; mudar o carrinho troca a chave', () async {
    await vm.start();
    server.failNext = ApiException.timeout;
    await vm.placeOrder();
    server.failNext = ApiException.network;
    await vm.placeOrder();
    expect(server.keys, hasLength(2));
    expect(server.keys[1], server.keys[0]);

    await cart.increment(cart.lines.single.lineId);
    await vm.placeOrder();
    expect(server.keys[2], isNot(server.keys[0]));
  });

  test('011-A: "Adicionar cartão" volta com o cartão novo já escolhido', () async {
    await vm.start();
    vm.selectPayment(PaymentMethod.credit);
    coordinator.newCard = SavedCard.fromJson({
      'id': 'card_new',
      'brand': 'mastercard',
      'last4': '4444',
      'holderName': 'ANA SOUZA',
      'expiryMonth': 6,
      'expiryYear': 2031,
    });
    await vm.addCard();
    expect(coordinator.events, contains('add_card'));
    expect(vm.selectedCardId, 'card_new');
    expect(vm.cardTiles, hasLength(2));
  });

  test('011-A: com 5 cartões o botão fica desativado e explica o limite', () async {
    server.savedCards = List.filled(5, anaCard);
    await vm.start();
    vm.selectPayment(PaymentMethod.credit);
    expect(vm.addCardButton.onPressed, isNull);
    expect(vm.addCardHint, 'Você já tem 5 cartões. Remova um para adicionar outro.');
    await vm.addCard();
    expect(coordinator.events, isNot(contains('add_card')));
  });

  group('cupom (022-A)', () {
    test('"Adicionar cupom" abre a folha com "Seus cupons"; "Usar" aplica e mostra o desconto', () async {
      await vm.start();
      expect(vm.couponButton.label, 'Adicionar cupom');
      await vm.openCoupons();
      await Future<void>.delayed(Duration.zero);
      final sheet = coordinator.sheet!();
      expect(sheet.items.single.code, 'BEMVINDO10');
      sheet.items.single.useButton.onPressed!();
      await Future<void>.delayed(Duration.zero);
      expect(server.applied, ['BEMVINDO10']);
      expect(coordinator.events, containsAllInOrder(['coupon_sheet', 'close_sheet']));
      expect(vm.summaryRows.map((r) => r.label), contains('Desconto (BEMVINDO10)'));
      expect(vm.summaryRows.firstWhere((r) => r.label == 'Desconto (BEMVINDO10)').value, '− R\$ 1,49');
      expect(vm.couponButton.label, 'Trocar cupom');
    });

    test('digitado é normalizado; recusa fica no campo e o carrinho não muda', () async {
      await vm.start();
      server.couponError = const ApiException(statusCode: 422, code: 'coupon_expired', message: 'Este cupom expirou.');
      vm.changeCouponCode(' venc ido ');
      await vm.applyCoupon();
      expect(server.applied, ['VENCIDO']);
      expect(vm.couponError, 'Este cupom expirou.');
      expect(vm.coupon, isNull);
      server.couponError = const ApiException(statusCode: 429, code: 'too_many_attempts', message: 'x');
      await vm.applyCoupon('NAOEXISTE');
      expect(vm.couponError, 'Muitas tentativas. Tente de novo mais tarde.');
    });

    test('trocar pede confirmação; "Manter" não troca; remover tira o desconto', () async {
      await vm.start();
      await vm.applyCoupon('CAFE10');
      coordinator.swap = false;
      await vm.applyCoupon('MENOS5');
      expect(coordinator.events, contains('swap:CAFE10>MENOS5'));
      expect(server.applied, ['CAFE10']);
      expect(vm.coupon!.code, 'CAFE10');
      coordinator.swap = true;
      await vm.applyCoupon('MENOS5');
      expect(vm.coupon!.code, 'MENOS5');
      vm.removeCouponButton!.onPressed!();
      await Future<void>.delayed(Duration.zero);
      expect((vm.coupon, vm.removeCouponButton), (null, null));
    });

    test('aviso coupon_removed (total_changed) aparece como mensagem', () async {
      await vm.start();
      server.failNext = const ApiException(statusCode: 409, code: 'total_changed', message: 'x', details: {
        'cart': {
          'lines': [],
          'count': 0,
          'deliveryType': 'deliver',
          'summary': {'subtotal': 14.9, 'deliveryFeeOriginal': 7, 'deliveryFee': 5, 'discount': 2, 'total': 19.9},
          'notices': [
            {'code': 'coupon_removed', 'message': 'O cupom CAFE10 saiu: o pedido ficou abaixo de R\$ 20,00.'},
          ],
        },
      });
      await vm.placeOrder();
      await settle();
      expect(coordinator.messages, contains('O cupom CAFE10 saiu: o pedido ficou abaixo de R\$ 20,00.'));
    });
  });
}
