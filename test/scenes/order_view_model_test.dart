import 'package:coffee_shop/scenes/order/order_coordinator.dart';
import 'package:coffee_shop/scenes/order/order_server.dart';
import 'package:coffee_shop/scenes/order/order_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

class FakeOrderServer implements OrderServer {
  final quotes = <DeliveryType>[];
  DeliveryType? placedType;
  PaymentMethod? placedPayment;
  final keys = <String>[];
  var keySeq = 0;
  ApiException? failNext;

  @override
  Address? get defaultAddress => testUser.address;

  @override
  Future<PriceSummary> quote({required DeliveryType deliveryType, required List<CartItem> items}) async {
    quotes.add(deliveryType);
    final subtotal = items.fold<double>(0, (s, i) => s + i.total);
    final fee = deliveryType == DeliveryType.deliver ? 5.0 : 0.0;
    return PriceSummary(
      subtotal: subtotal,
      deliveryFee: fee,
      deliveryFeeOriginal: fee == 0 ? 0 : 7.0,
      discount: fee == 0 ? 0 : 2.0,
      total: subtotal + fee,
      discountLabel: fee > 0 ? '1 desconto aplicado' : null,
    );
  }

  @override
  Future<Order> place({
    required DeliveryType deliveryType,
    required List<CartItem> items,
    required PaymentMethod paymentMethod,
    required String idempotencyKey,
    Address? address,
  }) async {
    keys.add(idempotencyKey);
    final fail = failNext;
    failNext = null;
    if (fail != null) throw fail;
    placedType = deliveryType;
    placedPayment = paymentMethod;
    return Order(
      id: 'ord_1',
      status: OrderStatus.placed,
      deliveryType: deliveryType,
      items: const [],
      summary: await quote(deliveryType: deliveryType, items: items),
      paymentMethod: paymentMethod,
      createdAt: DateTime(2026),
      estimatedMinutes: 10,
      address: address,
    );
  }

  @override
  String newIdempotencyKey() => 'key_${++keySeq}_abcdefghijklmnop';
}

class FakeOrderCoordinator implements OrderCoordinator {
  final events = <String>[];

  @override
  void back() => events.add('back');

  @override
  void goToTracking(String orderId) => events.add('tracking:$orderId');

  @override
  void showMessage(AppMessageViewModel message) => events.add('message');

  @override
  void sessionExpired() => events.add('session_expired');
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
    vm = OrderViewModel(server: server, coordinator: coordinator, cartStore: cart);
  });

  test('resumo em R\$: 14,90 + entrega 5,00 (de 7,00) = 19,90', () async {
    await vm.start();

    final rows = vm.summaryRows;
    expect(rows[0].value, 'R\$ 14,90');
    expect(rows[1].previousValue, 'R\$ 7,00');
    expect(rows[1].value, 'R\$ 5,00');
    expect(rows[2].value, 'R\$ 19,90');
    expect(vm.paymentTile.subtitle, 'R\$ 19,90');
    expect(vm.discountTile?.title, '1 desconto aplicado');
  });

  test('trocar para Retirar recalcula sem taxa de entrega', () async {
    await vm.start();
    vm.selectDeliveryType(1);
    await Future<void>.delayed(Duration.zero);

    expect(server.quotes.last, DeliveryType.pickUp);
    expect(vm.summaryRows.map((r) => r.label), ['Preço', 'Total']);
  });

  test('stepper altera o carrinho; chegar a zero esvazia a sacola', () async {
    await vm.start();
    final key = cart.items.single.key;

    vm.increment(key);
    expect(cart.count, 2);
    vm.decrement(key);
    vm.decrement(key);
    expect(vm.isEmpty, isTrue);
  });

  test('fazer pedido com Pix limpa o carrinho e abre o acompanhamento', () async {
    await vm.start();
    await vm.placeOrder();

    expect(server.placedType, DeliveryType.deliver);
    expect(server.placedPayment, PaymentMethod.pix);
    expect(cart.isEmpty, isTrue);
    expect(coordinator.events, contains('tracking:ord_1'));
  });

  test('repetir o pedido depois de falha usa a mesma chave; mudar o carrinho troca a chave', () async {
    await vm.start();
    server.failNext = ApiException.timeout;
    await vm.placeOrder();
    server.failNext = ApiException.network;
    await vm.placeOrder();
    expect(server.keys, hasLength(2));
    expect(server.keys[1], server.keys[0]);

    cart.increment(cart.items.single.key);
    await vm.placeOrder();
    expect(server.keys[2], isNot(server.keys[0]));
  });
}
