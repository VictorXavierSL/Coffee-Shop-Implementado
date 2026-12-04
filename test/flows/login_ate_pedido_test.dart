import 'dart:async';

import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_priority.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_texts.dart';
import 'package:coffee_shop/scenes/home/home_server.dart';
import 'package:coffee_shop/scenes/home/home_view_model.dart';
import 'package:coffee_shop/scenes/login/login_server.dart';
import 'package:coffee_shop/scenes/login/login_view_model.dart';
import 'package:coffee_shop/scenes/order/order_server.dart';
import 'package:coffee_shop/scenes/order/order_view_model.dart';
import 'package:coffee_shop/scenes/order_tracking/order_tracking_server.dart';
import 'package:coffee_shop/scenes/order_tracking/order_tracking_view_model.dart';
import 'package:coffee_shop/scenes/product_detail/product_detail_server.dart';
import 'package:coffee_shop/scenes/product_detail/product_detail_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../scenes/home_view_model_test.dart' show FakeHomeCoordinator;
import '../scenes/inter_screens_scenes_test.dart' show FakeDetailCoordinator, FakeTrackingCoordinator;
import '../scenes/login_view_model_test.dart' show FakeLoginCoordinator;
import '../scenes/order_view_model_test.dart' show FakeOrderCoordinator;

/// Cliente que deixa o teste derrubar uma rota (sem internet, fora do ar) uma vez.
class FlakyApi implements ApiClient {
  FlakyApi(this.inner);

  final ApiClient inner;
  final failures = <String, ApiException>{};

  @override
  Future<ApiResponse> send(ApiRequest request) {
    final key = '${request.method.name.toUpperCase()} ${request.path}';
    final error = failures.remove(key);
    if (error != null) return Future.error(error);
    return inner.send(request);
  }
}

/// App montado como na `AppDependencies`, mas com o simulador em memória e a latência escolhida.
class Flow {
  Flow({Duration latency = const Duration(milliseconds: 450)}) {
    api = FlakyApi(MockApiClient(latency: latency, demoMode: true));
    final client = AuthorizedApiClient(inner: api, sessionStore: session);
    auth = AuthRepository(api: client, sessionStore: session);
    catalog = CatalogRepository(api: client);
    orders = OrderRepository(api: client);
    maps = MapRepository(api: client);
    cards = CardRepository(api: client);
    coupons = CouponRepository(api: client);
    cart = CartStore(repository: CartRepository(api: client));
  }

  final session = InMemorySessionStore();
  late final CartStore cart;
  late final CardRepository cards;
  late final CouponRepository coupons;
  late final FlakyApi api;
  late final AuthRepository auth;
  late final CatalogRepository catalog;
  late final OrderRepository orders;
  late final MapRepository maps;

  LoginViewModel login(FakeLoginCoordinator c) => LoginViewModel(server: DefaultLoginServer(authRepository: auth), coordinator: c)
    ..onIdentifierChanged('ana@coffee.dev')
    ..onPasswordChanged('123456');

  HomeViewModel home(FakeHomeCoordinator c) => HomeViewModel(
        server: DefaultHomeServer(catalogRepository: catalog, authRepository: auth),
        coordinator: c,
        cartStore: cart,
        favoritesStore: FavoritesStore(),
        themeController: ThemeController(),
      );

  ProductDetailViewModel detail(String id, FakeDetailCoordinator c) => ProductDetailViewModel(
        productId: id,
        server: DefaultProductDetailServer(catalogRepository: catalog),
        coordinator: c,
        cartStore: cart,
        favoritesStore: FavoritesStore(),
      );

  OrderViewModel order(FakeOrderCoordinator c) =>
      OrderViewModel(
          server: DefaultOrderServer(
              orderRepository: orders,
              authRepository: auth,
              cardRepository: cards,
              couponRepository: coupons),
          coordinator: c,
          cartStore: cart);

  OrderTrackingViewModel tracking(String id, FakeTrackingCoordinator c) =>
      OrderTrackingViewModel(orderId: id, server: DefaultOrderTrackingServer(orderRepository: orders, mapRepository: maps), coordinator: c);
}

/// Roda [action] avançando o relógio de 50 em 50 ms e devolve as frases de loading que
/// apareceram em tela inteira, na ordem.
Future<List<String>> drive(WidgetTester tester, InterScreenController vm, Future<void> Function() action) async {
  final labels = <String>[];
  void listen() {
    final l = vm.blockingLoadingLabel;
    if (l != null && (labels.isEmpty || labels.last != l)) labels.add(l);
  }

  (vm as ChangeNotifier).addListener(listen);
  var done = false;
  unawaited(action().whenComplete(() => done = true));
  for (var i = 0; i < 200 && !done; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pump(const Duration(milliseconds: 700)); // o loading fica no mínimo 600 ms
  vm.removeListener(listen);
  expect(done, isTrue, reason: 'a ação terminou');
  return labels;
}

void main() {
  tearDown(InterScreenEnvironment.reset);

  testWidgets('fluxo feliz: login → cardápio → detalhes → pedido → acompanhamento, com os loadings', (tester) async {
    final app = Flow();

    final loginNav = FakeLoginCoordinator();
    final login = app.login(loginNav);
    expect(await drive(tester, login, login.submit), [InterScreenTexts.login]);
    expect(loginNav.homeCalls, 1);
    expect(login.interScreen, isNull);

    final homeNav = FakeHomeCoordinator();
    final home = app.home(homeNav);
    expect(await drive(tester, home, home.load), [InterScreenTexts.homeFirstLoad]);
    expect(home.status, HomeStatus.ready);
    expect(home.products, isNotEmpty);
    final product = home.products.first;

    final detailNav = FakeDetailCoordinator();
    final detail = app.detail(product.id, detailNav);
    expect(await drive(tester, detail, detail.load), [InterScreenTexts.productDetail]);
    await drive(tester, detail, detail.buyNow);
    expect(detailNav.events, ['order']);
    expect(app.cart.isEmpty, isFalse);

    final orderNav = FakeOrderCoordinator();
    final order = app.order(orderNav);
    expect(await drive(tester, order, order.start), isEmpty, reason: 'a cotação usa o loading compacto');
    payByCard(order); // o loading de tela inteira é do envio com cartão (o Pix tem tela própria, 015)
    expect(await drive(tester, order, order.placeOrder), [InterScreenTexts.processingPayment]);
    await tester.pump();
    expect(orderNav.events, contains('result:approved'));
    final tracked = orderNav.events.singleWhere((e) => e.startsWith('tracking:'));
    expect(app.cart.isEmpty, isTrue);

    final trackingNav = FakeTrackingCoordinator();
    final tracking = app.tracking(tracked.substring('tracking:'.length), trackingNav);
    expect(await drive(tester, tracking, tracking.load), [InterScreenTexts.tracking]);
    expect(tracking.order, isNotNull);
    expect(tracking.interScreen, isNull);

    for (final vm in [login, home, detail, order, tracking]) {
      vm.dispose();
    }
  });

  testWidgets('servidor rápido (~20 ms, como o local): só o envio do pedido mostra o café, por 1,2 s', (tester) async {
    final app = Flow(latency: const Duration(milliseconds: 20));
    final login = app.login(FakeLoginCoordinator());
    expect(await drive(tester, login, login.submit), isEmpty);
    final home = app.home(FakeHomeCoordinator());
    expect(await drive(tester, home, home.load), isEmpty);
    final orderNav = FakeOrderCoordinator();
    await drive(tester, home, () => app.cart.add(home.products.first));
    final order = app.order(orderNav);
    await drive(tester, order, order.start);
    payByCard(order); // o loading de tela inteira é do envio com cartão (o Pix tem tela própria, 015)
    // Decisão do dono (2026-12-02): o envio do pedido mostra o café fumegante na hora e por no
    // mínimo 1,2 s, mesmo com o servidor rápido; os outros loadings seguem a regra dos 300 ms.
    var visibleSince = -1;
    var visibleFor = 0;
    var clock = 0;
    void watch() {
      if (order.blockingLoadingLabel != null && visibleSince < 0) visibleSince = clock;
      if (order.blockingLoadingLabel == null && visibleSince >= 0 && visibleFor == 0) visibleFor = clock - visibleSince;
    }

    order.addListener(watch);
    var placed = false;
    unawaited(order.placeOrder().whenComplete(() => placed = true));
    for (var i = 0; i < 60 && !placed; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      clock += 50;
    }
    order.removeListener(watch);
    expect(visibleSince, lessThanOrEqualTo(50), reason: 'aparece na hora');
    expect(visibleFor, greaterThanOrEqualTo(1150), reason: 'fica no mínimo 1,2 s');
    expect(orderNav.events.where((e) => e.startsWith('tracking:')), hasLength(1));
    for (final vm in [login, home, order]) {
      vm.dispose();
    }
  });

  testWidgets('inter telas no caminho: sem internet no cardápio, fora do ar no pedido, depois o acompanhamento', (tester) async {
    final app = Flow();
    InterScreenEnvironment.probe = () async {}; // a rede "volta" na primeira consulta
    final login = app.login(FakeLoginCoordinator());
    await drive(tester, login, login.submit);

    app.api.failures['GET /categories'] = ApiException.noInternet;
    final home = app.home(FakeHomeCoordinator());
    await drive(tester, home, home.load);
    expect(home.interScreen?.kind, InterScreenKind.noInternet);
    expect(home.interScreenState!.title, 'Sem conexão com a internet');
    // A rede volta: a leitura repete sozinha e o café passa.
    for (var i = 0; i < 100 && home.interScreenState?.networkRestored != true; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(home.interScreenState!.networkRestored, isTrue);
    expect(home.status, HomeStatus.ready);
    home.interScreenState!.onRecovered!();
    expect(home.interScreen, isNull);

    await drive(tester, home, () => app.cart.add(home.products.first));
    final orderNav = FakeOrderCoordinator();
    final order = app.order(orderNav);
    await drive(tester, order, order.start);
    payByCard(order); // o loading de tela inteira é do envio com cartão (o Pix tem tela própria, 015)
    app.api.failures['POST /orders'] = ApiException.network;
    await drive(tester, order, order.placeOrder);
    expect(order.interScreen?.kind, InterScreenKind.serverDown);
    expect(order.interScreenState!.title, 'Estamos fora do ar');
    expect(app.cart.isEmpty, isFalse, reason: 'o carrinho fica');

    var ok = false;
    await drive(tester, order, () async => ok = await order.interScreenState!.onRetry!());
    expect(ok, isTrue);
    expect(orderNav.events.where((e) => e.startsWith('tracking:')), isEmpty, reason: 'só depois do café cobrir');
    order.interScreenState!.onRecovered!();
    await tester.pump();
    expect(orderNav.events.where((e) => e.startsWith('tracking:')), hasLength(1));
    expect(app.cart.isEmpty, isTrue);

    for (final vm in [login, home, order]) {
      vm.dispose();
    }
  });

  testWidgets('sessão expirada no pedido vai ao login sem perder o carrinho', (tester) async {
    final app = Flow();
    final login = app.login(FakeLoginCoordinator());
    await drive(tester, login, login.submit);
    final home = app.home(FakeHomeCoordinator());
    await drive(tester, home, home.load);
    await drive(tester, home, () => app.cart.add(home.products.first));
    final orderNav = FakeOrderCoordinator();
    final order = app.order(orderNav);
    await drive(tester, order, order.start);
    payByCard(order); // o loading de tela inteira é do envio com cartão (o Pix tem tela própria, 015)
    app.api.failures['POST /orders'] = const ApiException(statusCode: 401, code: 'unauthorized', message: 'x');
    await drive(tester, order, order.placeOrder);
    expect(orderNav.events, contains('session_expired'));
    expect(app.cart.isEmpty, isFalse);
    for (final vm in [login, home, order]) {
      vm.dispose();
    }
  });
}

/// Cartão salvo da Ana + código de segurança: o envio que mostra "Processando pagamento…".
void payByCard(OrderViewModel order) {
  order.selectPayment(PaymentMethod.credit);
  order.changeCvv('123');
}
