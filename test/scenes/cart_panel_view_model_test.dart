import 'package:coffee_shop/scenes/cart_panel/cart_panel_coordinator.dart';
import 'package:coffee_shop/scenes/cart_panel/cart_panel_server.dart';
import 'package:coffee_shop/scenes/cart_panel/cart_panel_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart' hide CartPanelViewModel;
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

class _Server implements CartPanelServer {
  Address? address = testUser.address;

  @override
  Address? get defaultAddress => address;
}

class _Coordinator implements CartPanelCoordinator {
  final events = <String>[];

  @override
  void close() => events.add('close');

  @override
  void openOrder() => events.add('order');

  @override
  Future<void> openAddressForm() async => events.add('address_form');

  @override
  void browse() => events.add('browse');

  @override
  void openPix(String orderId) => events.add('pix:$orderId');

  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');

  @override
  Future<void> editLine(CartLine line) async => events.add('edit:${line.lineId}');
}

/// Carrinho do servidor (simulador em memória) com a Ana logada.
Future<CartStore> serverCart() async {
  final session = InMemorySessionStore();
  final api = AuthorizedApiClient(inner: MockApiClient(latency: Duration.zero), sessionStore: session);
  await AuthRepository(api: api, sessionStore: session).login(identifier: 'ana@coffee.dev', password: '123456');
  return CartStore(repository: CartRepository(api: api));
}

/// Onda 4 (007 US2): testes leves do painel lateral (os robustos ficam para a onda 7).
void main() {
  test('abre lendo o servidor; "+"/"−" vão ao servidor; "−" na última unidade remove', () async {
    final cart = await serverCart();
    final coordinator = _Coordinator();
    final vm = CartPanelViewModel(server: _Server(), coordinator: coordinator, cartStore: cart);
    expect(vm.isLoading, isTrue);

    await vm.start();
    expect(vm.panel.state?.kind, StateViewKind.empty, reason: 'sacola vazia');

    await cart.add(testProduct(id: 'p_caffe_mocha'));
    final line = vm.lines.single.lineId;
    await vm.increment(line);
    expect(vm.panel.title, 'Sua sacola (2)');
    expect(vm.panel.subtotalLabel, 'R\$ 29,80');

    await vm.decrement(line);
    await vm.decrement(line);
    expect(vm.lines, isEmpty);
    expect(coordinator.events, isEmpty);
  });

  test('limite de 20 unidades vira mensagem curta', () async {
    final cart = await serverCart();
    final coordinator = _Coordinator();
    final vm = CartPanelViewModel(server: _Server(), coordinator: coordinator, cartStore: cart);
    await vm.start();
    await cart.add(testProduct(id: 'p_caffe_mocha'), quantity: 20);
    await vm.increment(vm.lines.single.lineId);
    expect(coordinator.events, ['message:Cada item pode ter no máximo 20 unidades.']);
    expect(vm.lines.single.quantity, 20);
  });

  test('erro ao abrir: compacto com "Tentar novamente"', () async {
    final session = InMemorySessionStore(); // sem login → 401
    final api = AuthorizedApiClient(inner: MockApiClient(latency: Duration.zero), sessionStore: session);
    final vm = CartPanelViewModel(
        server: _Server(), coordinator: _Coordinator(), cartStore: CartStore(repository: CartRepository(api: api)));
    await vm.start();
    expect(vm.error, isNotNull);
    expect(vm.panel.state?.kind, StateViewKind.error);
    expect(vm.panel.state?.action?.label, 'Tentar novamente');
  });

  test('"Ver carrinho completo" abre o pedido; sem endereço mostra o aviso e o cadastro', () async {
    final cart = CartStore()..add(testProduct());
    final server = _Server()..address = null;
    final coordinator = _Coordinator();
    final vm = CartPanelViewModel(server: server, coordinator: coordinator, cartStore: cart);
    await vm.start();

    expect(vm.panel.notice, isNotNull);
    expect(vm.panel.noticeAction?.label, 'Cadastrar endereço');
    await vm.registerAddress();
    vm.panel.openCart.onPressed!();
    expect(coordinator.events, ['address_form', 'order']);
  });

  test('015 US3: Pix valendo → aviso "Você tem um Pix aguardando pagamento" com "Ver Pix"', () async {
    final session = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: MockApiClient(latency: Duration.zero), sessionStore: session);
    await AuthRepository(api: api, sessionStore: session).login(identifier: 'ana@coffee.dev', password: '123456');
    final cart = CartStore(repository: CartRepository(api: api));
    await cart.add(testProduct(id: 'p_caffe_mocha'));
    final order = await OrderRepository(api: api).checkout(
      deliveryType: DeliveryType.pickUp,
      paymentMethod: PaymentMethod.pix,
      idempotencyKey: OrderRepository.newIdempotencyKey(),
    );
    expect(order.status, OrderStatus.awaitingPayment);
    expect(order.pix?.status, PixStatus.awaiting);

    final coordinator = _Coordinator();
    final vm = CartPanelViewModel(server: _Server(), coordinator: coordinator, cartStore: cart);
    await vm.start();
    expect(vm.panel.notice, 'Você tem um Pix aguardando pagamento');
    expect(vm.panel.noticeAction?.label, 'Ver Pix');
    vm.panel.noticeAction!.onPressed!();
    expect(coordinator.events, ['pix:${order.id}']);
  });

  test('023: linha personalizada mostra o resumo e "Editar" abre os detalhes da linha', () async {
    final cart = await serverCart();
    final coordinator = _Coordinator();
    final vm = CartPanelViewModel(server: _Server(), coordinator: coordinator, cartStore: cart);
    await vm.start();
    await cart.add(testProduct(id: 'p_caffe_mocha'), customization: const Customization(milk: 'milk_oat'));
    final tile = vm.panel.lines.single;
    expect(tile.customizationSummary, 'Aveia');
    tile.onEdit!();
    expect(coordinator.events, ['edit:${cart.lines.single.lineId}']);
  });
}
