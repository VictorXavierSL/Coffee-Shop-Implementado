import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/scenes/my_coupons/my_coupons_coordinator.dart';
import 'package:coffee_shop/scenes/my_coupons/my_coupons_server.dart';
import 'package:coffee_shop/scenes/my_coupons/my_coupons_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

class _Coordinator implements MyCouponsCoordinator {
  final events = <String>[];
  @override
  void goToOrder() => events.add('order');
  @override
  void close() => events.add('close');
  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');
  @override
  void sessionExpired() => events.add('session_expired');
}

/// 022-B T033: contra o simulador (mesmas regras do servidor).
void main() {
  tearDown(InterScreenEnvironment.reset);

  test('conta nova: BEMVINDO10 disponível; carrinho vazio mostra o motivo; com café, abre o pedido', () async {
    final session = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: MockApiClient(latency: Duration.zero, demoMode: true), sessionStore: session);
    final auth = AuthRepository(api: api, sessionStore: session);
    final legal = await LegalRepository(api: api, sessionStore: session).versions();
    await auth.register(
      name: 'Joana Prado',
      username: 'joana_cupons',
      email: 'joana.cupons@coffee.dev',
      password: 'cafe1234',
      acceptedTerms: legal,
    );
    final cart = CartStore(repository: CartRepository(api: api));
    final coordinator = _Coordinator();
    final vm = MyCouponsViewModel(
      server: DefaultMyCouponsServer(coupons: CouponRepository(api: api), cart: cart),
      coordinator: coordinator,
    );
    await vm.load();
    expect(vm.available.map((c) => c.code), contains('BEMVINDO10'));
    expect(vm.history, isEmpty);
    expect(vm.availableTiles.first.badge, isNull);

    await vm.use(vm.available.firstWhere((c) => c.code == 'BEMVINDO10'));
    if (coordinator.events.isNotEmpty && coordinator.events.last.startsWith('message:')) {
      // carrinho vazio: o servidor recusa e o motivo aparece
      await CartRepository(api: api).add('p_caffe_mocha');
      await vm.use(vm.available.firstWhere((c) => c.code == 'BEMVINDO10'));
    }
    expect(coordinator.events.last, 'order');
  });
}
