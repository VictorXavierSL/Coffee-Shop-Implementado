import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/app/post_login_router.dart';
import 'package:coffee_shop/scenes/address_form/address_form_server.dart';
import 'package:coffee_shop/scenes/address_form/address_form_view_model.dart';
import 'package:coffee_shop/scenes/login/login_server.dart';
import 'package:coffee_shop/scenes/login/login_view_model.dart';
import 'package:coffee_shop/scenes/terms_acceptance/terms_acceptance_server.dart';
import 'package:coffee_shop/scenes/terms_acceptance/terms_acceptance_view_model.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../scenes/login_view_model_test.dart' show FakeLoginCoordinator;
import '../scenes/onda2_scenes_test.dart' show FakeAddressCoordinator, FakeTermsCoordinator;

/// 014-A T011 (e a ordem da 021-A T022): com o simulador e os repositórios reais, a conta sem
/// endereço passa pela tela de endereço antes da Home; com termos novos, o aceite vem antes.
class _App {
  _App() {
    final client = AuthorizedApiClient(inner: api, sessionStore: session);
    auth = AuthRepository(api: client, sessionStore: session);
    legal = LegalRepository(api: client, sessionStore: session);
    address = AddressRepository(api: client, sessionStore: session);
  }

  static const demoKey = 'chave-de-teste';
  final api = MockApiClient(latency: Duration.zero, demoMode: true, demoKey: demoKey);
  final session = InMemorySessionStore();
  late final AuthRepository auth;
  late final LegalRepository legal;
  late final AddressRepository address;

  /// Entra pela cena de login e devolve o usuário com que a fila pós-login começa.
  Future<User> signIn(String identifier) async {
    final coordinator = FakeLoginCoordinator();
    final vm = LoginViewModel(server: DefaultLoginServer(authRepository: auth), coordinator: coordinator)
      ..onIdentifierChanged(identifier)
      ..onPasswordChanged('123456');
    await vm.submit();
    expect(coordinator.homeCalls, 1, reason: 'entrou');
    return auth.currentUser!;
  }

  AddressFormViewModel addressForm(FakeAddressCoordinator c) => AddressFormViewModel(
      server: DefaultAddressFormServer(addressRepository: address, authRepository: auth), coordinator: c, firstAccess: true);

  Future<void> publishTerms() async {
    final r = await api.send(const ApiRequest(
      method: HttpMethod.post,
      path: '/demo/legal/terms/publish',
      headers: {'X-Demo-Key': demoKey},
      body: {'changesSummary': 'Mudamos o prazo de guarda dos pedidos.'},
    ));
    expect(r.statusCode, 200);
  }
}

void main() {
  tearDown(InterScreenEnvironment.reset);

  test('Davi (sem endereço) entra → endereço obrigatório → Home', () async {
    final app = _App();
    final user = await app.signIn('davi');
    expect(PostLoginRouter.stepsFor(user), [LoginStep.address, LoginStep.home]);

    final coordinator = FakeAddressCoordinator();
    final vm = app.addressForm(coordinator);
    vm.onCepChanged('77001-002');
    await pumpEventQueue();
    expect(vm.cepOk, isTrue);
    expect(vm.district, 'Plano Diretor Norte');
    vm
      ..onBlock('Quadra 104 Norte')
      ..onLot('10');
    await vm.save();
    await pumpEventQueue();
    // 014-B: o passo do mapa abre; no simulador é sempre o plano B (salva com o ponto pendente).
    expect((vm.onMapStep, vm.mapDown), (true, true));
    await vm.confirmPoint();
    await pumpEventQueue();

    final saved = coordinator.savedUser!;
    expect(saved.hasAddress, isTrue);
    expect(PostLoginRouter.nextFor(saved), LoginStep.home);
    expect((await app.auth.me()).deliveryAddress?.cep, '77001002', reason: 'o servidor guardou');
  });

  test('CEP de fora de Palmas não deixa passar da tela de endereço', () async {
    final app = _App();
    await app.signIn('davi@coffee.dev');
    final coordinator = FakeAddressCoordinator();
    final vm = app.addressForm(coordinator);
    vm.onCepChanged('01001-000');
    await pumpEventQueue();
    expect(vm.cepOk, isFalse);
    await vm.save();
    expect(coordinator.savedUser, isNull);
    expect(PostLoginRouter.nextFor(app.auth.currentUser!), LoginStep.address);
  });

  test('Ana (com endereço) vai direto à Home', () async {
    final app = _App();
    final user = await app.signIn('ana');
    expect(PostLoginRouter.stepsFor(user), [LoginStep.home]);
  });

  test('termos novos + sem endereço: aceite primeiro, depois endereço, depois Home', () async {
    final app = _App();
    await app.publishTerms();
    final user = await app.signIn('davi');
    expect(PostLoginRouter.stepsFor(user), [LoginStep.terms, LoginStep.address, LoginStep.home]);

    final termsCoordinator = FakeTermsCoordinator();
    final terms = TermsAcceptanceViewModel(
        server: DefaultTermsAcceptanceServer(legalRepository: app.legal, authRepository: app.auth),
        coordinator: termsCoordinator);
    await terms.load();
    expect(terms.title, 'Atualizamos nossos termos');
    terms.toggle(true);
    await terms.accept();
    await pumpEventQueue();
    expect(PostLoginRouter.nextFor(termsCoordinator.acceptedUser!), LoginStep.address);
  });
}
