import 'dart:async';

import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_priority.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_texts.dart';
import 'package:coffee_shop/scenes/home/home_view_model.dart';
import 'package:coffee_shop/scenes/launch/launch_view_model.dart';
import 'package:coffee_shop/scenes/login/login_view_model.dart';
import 'package:coffee_shop/scenes/order/order_view_model.dart';
import 'package:coffee_shop/scenes/order_tracking/order_tracking_coordinator.dart';
import 'package:coffee_shop/scenes/order_tracking/order_tracking_server.dart';
import 'package:coffee_shop/scenes/order_tracking/order_tracking_view_model.dart';
import 'package:coffee_shop/scenes/product_detail/product_detail_coordinator.dart';
import 'package:coffee_shop/scenes/product_detail/product_detail_server.dart';
import 'package:coffee_shop/scenes/product_detail/product_detail_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';
import '../widget_test.dart' show FakeLaunchCoordinator, FakeLaunchServer;
import 'home_view_model_test.dart' show FakeHomeCoordinator, FakeHomeServer;
import 'login_view_model_test.dart' show FakeLoginCoordinator, FakeLoginServer;
import 'order_view_model_test.dart' show FakeOrderCoordinator, FakeOrderServer;

/// Servidor de login que espera um sinal (para ver o loading aparecer).
class SlowLoginServer extends FakeLoginServer {
  final gate = Completer<void>();

  @override
  Future<User> login({required String identifier, required String password}) async {
    await gate.future;
    return super.login(identifier: identifier, password: password);
  }
}

class FakeDetailServer implements ProductDetailServer {
  ApiException? error;

  @override
  Future<Product> product(String id) async {
    if (error != null) throw error!;
    return testProduct(id: id);
  }

  @override
  Future<ReviewPage> reviews(String id, {int offset = 0}) async =>
      const ReviewPage(average: 0, total: 0, items: []);
}

class FakeDetailCoordinator implements ProductDetailCoordinator {
  final events = <String>[];

  @override
  void back() => events.add('back');

  @override
  void goToOrder() => events.add('order');

  @override
  void openCartPanel() => events.add('cart_panel');

  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');

  @override
  void sessionExpired() => events.add('session_expired');
}

class FakeTrackingServer implements OrderTrackingServer {
  ApiException? error;

  @override
  Future<Order> order(String id) async {
    if (error != null) throw error!;
    throw StateError('não usado');
  }

  @override
  Future<Order> advanceDemo(String id) => order(id);

  @override
  Future<DeliveryMap> map(String id) async => throw error ?? StateError('não usado');
}

class FakeTrackingCoordinator implements OrderTrackingCoordinator {
  final events = <String>[];

  @override
  void goToHome() => events.add('home');

  @override
  void showMessage(AppMessageViewModel message) => events.add('message');

  @override
  void sessionExpired() => events.add('session_expired');
}

const productNotFound = ApiException(statusCode: 404, code: 'product_not_found', message: 'x');

void main() {
  tearDown(InterScreenEnvironment.reset);

  group('US1 — loading com a frase de cada fluxo (T014)', () {
    testWidgets('login: "Entrando…" depois de 300 ms; some ao terminar', (tester) async {
      final server = SlowLoginServer();
      final coordinator = FakeLoginCoordinator();
      final vm = LoginViewModel(server: server, coordinator: coordinator)
        ..onIdentifierChanged('ana@coffee.dev')
        ..onPasswordChanged('123456');
      unawaited(vm.submit());
      await tester.pump(const Duration(milliseconds: 299));
      expect(vm.blockingLoadingLabel, isNull);
      await tester.pump(const Duration(milliseconds: 2));
      expect(vm.blockingLoadingLabel, InterScreenTexts.login);
      expect(vm.interScreenState!.title, 'Entrando…');
      server.gate.complete();
      await tester.pump(const Duration(milliseconds: 600));
      expect(vm.blockingLoadingLabel, isNull);
      expect(coordinator.homeCalls, 1);
    });

    test('frases da onda 1', () {
      expect(InterScreenTexts.launch, 'Preparando seu café…');
      expect(InterScreenTexts.homeFirstLoad, 'Preparando seu cardápio…');
      expect(InterScreenTexts.productDetail, 'Moendo os grãos…');
      expect(InterScreenTexts.placeOrder, 'Enviando seu pedido…');
      expect(InterScreenTexts.tracking, 'Localizando seu pedido…');
    });

    test('resposta rápida: nenhum loading (não pisca)', () async {
      final vm = HomeViewModel(
        server: FakeHomeServer(),
        coordinator: FakeHomeCoordinator(),
        cartStore: CartStore(),
        favoritesStore: FavoritesStore(),
        themeController: ThemeController(),
      );
      final labels = <String?>[];
      vm.addListener(() => labels.add(vm.blockingLoadingLabel));
      await vm.load();
      expect(labels.whereType<String>(), isEmpty);
      expect(vm.status, HomeStatus.ready);
    });
  });

  group('US2 — cada erro previsto tem sua inter tela (T017)', () {
    HomeViewModel home(FakeHomeServer server) => HomeViewModel(
          server: server,
          coordinator: FakeHomeCoordinator(),
          cartStore: CartStore(),
          favoritesStore: FavoritesStore(),
          themeController: ThemeController(),
        );

    test('Home: sem internet, fora do ar e erro inesperado em tela inteira', () async {
      for (final (error, kind, title) in [
        (noInternet, StateViewKind.noInternet, 'Sem conexão com a internet'),
        (networkDown, StateViewKind.serverDown, 'Estamos fora do ar'),
        (ApiException.timeout, StateViewKind.serverDown, 'Estamos fora do ar'),
        (serverError, StateViewKind.error, 'Algo deu errado.'),
      ]) {
        final server = FakeHomeServer()..loadError = error;
        final vm = home(server);
        await vm.load();
        expect(vm.interScreenState!.kind, kind, reason: error.code);
        expect(vm.interScreenState!.title, title);
        expect(vm.interScreenState!.message, isNot(contains('deslig')));
        vm.dispose();
      }
    });

    test('Home: "Tentar novamente" no fora do ar carrega por baixo e o café revela', () async {
      final server = FakeHomeServer()..loadError = networkDown;
      final vm = home(server);
      await vm.load();
      server.loadError = null;
      expect(await vm.interScreenState!.onRetry!(), isTrue);
      expect(vm.status, HomeStatus.ready);
      vm.interScreenState!.onRecovered!();
      expect(vm.interScreenState, isNull);
    });

    test('Detalhes: café inexistente → copo vazio; "Voltar ao cardápio" volta', () async {
      final server = FakeDetailServer()..error = productNotFound;
      final coordinator = FakeDetailCoordinator();
      final vm = ProductDetailViewModel(
        productId: 'p_x',
        server: server,
        coordinator: coordinator,
        cartStore: CartStore(),
        favoritesStore: FavoritesStore(),
      );
      await vm.load();
      final state = vm.interScreenState!;
      expect(state.kind, StateViewKind.unavailable);
      expect(state.animation, StateAnimationId.cupEmpty);
      expect(state.title, 'Este café está indisponível.');
      expect(state.action!.label, 'Voltar ao cardápio');
      expect(await state.onRetry!(), isTrue);
      state.onRecovered!();
      expect(coordinator.events, ['back']);
    });

    test('Acompanhamento: pedido inexistente → copo vazio com "Ir para o início"', () async {
      final coordinator = FakeTrackingCoordinator();
      final vm = OrderTrackingViewModel(
        orderId: 'ord_x',
        server: FakeTrackingServer()..error = const ApiException(statusCode: 404, code: 'order_not_found', message: 'x'),
        coordinator: coordinator,
      );
      await vm.load();
      final state = vm.interScreenState!;
      expect(state.kind, StateViewKind.notFound);
      expect(state.title, 'Não encontramos este pedido.');
      expect(state.action!.label, 'Ir para o início');
      state.action!.onPressed!();
      expect(coordinator.events, ['home']);
    });

    test('Login: senha errada e conta bloqueada (com os minutos) no formulário', () async {
      final server = FakeLoginServer();
      final vm = LoginViewModel(server: server, coordinator: FakeLoginCoordinator())
        ..onIdentifierChanged('ana@coffee.dev')
        ..onPasswordChanged('errada1');
      server.error = invalidCredentials;
      await vm.submit();
      expect(vm.formError, 'Usuário ou senha incorretos.');
      server.error = const ApiException(
          statusCode: 429, code: 'account_locked', message: 'x', details: {'retryAfterSeconds': 840});
      await vm.submit();
      expect(vm.formError, 'Muitas tentativas. Tente novamente em 14 minutos.');
      expect(vm.interScreen, isNull);
    });

    test('Pedido: forma de pagamento recusada vira mensagem no pagamento', () async {
      final server = FakeOrderServer();
      final coordinator = FakeOrderCoordinator();
      final vm = OrderViewModel(server: server, coordinator: coordinator, cartStore: CartStore()..add(testProduct()));
      await vm.start();
      server.failNext = const ApiException(statusCode: 422, code: 'invalid_payment_method', message: 'x');
      await vm.placeOrder();
      expect(coordinator.events, ['message']);
      expect(vm.interScreen, isNull);
    });

    test('Launch: fora do ar mantém a sessão e mostra a tela de fora do ar', () async {
      final server = FakeLaunchServer(hasSession: true, error: networkDown);
      final coordinator = FakeLaunchCoordinator();
      final vm = LaunchViewModel(server: server, coordinator: coordinator, minimumSplash: Duration.zero);
      await vm.start();
      expect(vm.interScreen!.kind, InterScreenKind.serverDown);
      expect(server.discarded, isFalse);
      expect(coordinator.destination, isNull);
    });
  });

  group('US3 — prioridade e recuperação (T020)', () {
    test('fora do ar + sessão expirada → só fora do ar; ao voltar, login; o carrinho fica', () async {
      final server = FakeOrderServer();
      final coordinator = FakeOrderCoordinator();
      final cart = CartStore()..add(testProduct());
      final vm = OrderViewModel(server: server, coordinator: coordinator, cartStore: cart);
      await vm.start();

      server.failNext = networkDown;
      await vm.placeOrder();
      expect(vm.interScreen!.kind, InterScreenKind.serverDown);

      server.failNext = unauthorized;
      expect(await vm.retry(), isFalse);
      expect(coordinator.events, ['session_expired']);
      expect(cart.isEmpty, isFalse, reason: 'sessão expirada não descarta o carrinho');
    });

    test('várias tentativas falhando → uma tela só; o envio usa a mesma chave', () async {
      final server = FakeOrderServer();
      final vm = OrderViewModel(server: server, coordinator: FakeOrderCoordinator(), cartStore: CartStore()..add(testProduct()));
      await vm.start();
      for (var i = 0; i < 3; i++) {
        server.failNext = ApiException.timeout;
        if (i == 0) {
          await vm.placeOrder();
        } else {
          await vm.retry();
        }
      }
      expect(vm.interScreen!.kind, InterScreenKind.serverDown);
      expect(server.keys.toSet(), hasLength(1));
    });

    test('pedido enviado na repetição: carrinho limpo e acompanhamento só depois do café cobrir', () async {
      final server = FakeOrderServer();
      final coordinator = FakeOrderCoordinator();
      final cart = CartStore()..add(testProduct());
      final vm = OrderViewModel(server: server, coordinator: coordinator, cartStore: cart);
      await vm.start();
      vm.selectPayment(PaymentMethod.credit); // o Pix (015) não usa o loading de tela inteira
      vm.changeCvv('123');
      server.failNext = networkDown;
      await vm.placeOrder();
      expect(await vm.retry(), isTrue);
      expect(coordinator.events, isNot(contains('tracking:ord_1')));
      expect(cart.isEmpty, isFalse);
      vm.recovered();
      await Future<void>.delayed(Duration.zero); // o resultado do pagamento abre e devolve o destino
      expect(coordinator.events, contains('result:approved'));
      expect(coordinator.events, contains('tracking:ord_1'));
      expect(cart.isEmpty, isTrue);
    });
  });
}
