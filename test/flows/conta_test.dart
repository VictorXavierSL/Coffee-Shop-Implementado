import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/app/post_login_router.dart';
import 'package:coffee_shop/scenes/login/login_server.dart';
import 'package:coffee_shop/scenes/login/login_view_model.dart';
import 'package:coffee_shop/scenes/password/password_coordinator.dart';
import 'package:coffee_shop/scenes/password/password_server.dart';
import 'package:coffee_shop/scenes/password/password_view_model.dart';
import 'package:coffee_shop/scenes/password_recovery/password_recovery_server.dart';
import 'package:coffee_shop/scenes/password_recovery/password_recovery_view_model.dart';
import 'package:coffee_shop/scenes/register/register_server.dart';
import 'package:coffee_shop/scenes/register/register_view_model.dart';
import 'package:coffee_shop/scenes/welcome/welcome_server.dart';
import 'package:coffee_shop/scenes/welcome/welcome_view_model.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../scenes/login_view_model_test.dart' show FakeLoginCoordinator;
import '../scenes/onda2_scenes_test.dart'
    show FakeRecoveryCoordinator, FakeRegisterCoordinator, FakeWelcomeCoordinator;

/// 005 T072: os caminhos da conta com o simulador e os repositórios reais, como num celular
/// (lembrete guardado no cofre). "Fechar o app" = sessão em memória perdida; o cofre fica.
class _Phone {
  _Phone() : db = MockDatabase(now: () => _Phone.clock) {
    api = MockApiClient(database: db, latency: Duration.zero, demoMode: true);
    open();
  }

  static DateTime clock = DateTime.utc(2026, 12, 3, 12);
  final MockDatabase db;
  late final MockApiClient api;
  final vault = MemoryRememberVault();
  late InMemorySessionStore session;
  late AuthRepository auth;
  late LegalRepository legal;

  /// Abre o app: sessão vazia, o mesmo cofre e o mesmo servidor.
  void open() {
    session = InMemorySessionStore();
    final client = AuthorizedApiClient(inner: api, sessionStore: session);
    auth = AuthRepository(api: client, sessionStore: session, vault: vault);
    legal = LegalRepository(api: client, sessionStore: session);
  }

  Future<int> login(String identifier, String password) async {
    final coordinator = FakeLoginCoordinator();
    await (LoginViewModel(server: DefaultLoginServer(authRepository: auth), coordinator: coordinator)
          ..onIdentifierChanged(identifier)
          ..onPasswordChanged(password))
        .submit();
    return coordinator.homeCalls;
  }

  Future<List<String>> welcome(RememberedAccount account) async {
    final coordinator = FakeWelcomeCoordinator();
    await WelcomeViewModel(account: account, server: DefaultWelcomeServer(authRepository: auth), coordinator: coordinator)
        .enter();
    return coordinator.events;
  }
}

void main() {
  tearDown(InterScreenEnvironment.reset);
  setUp(() => _Phone.clock = DateTime.utc(2026, 12, 3, 12));

  test('cadastro → Home (com aceite; pede o endereço antes)', () async {
    final phone = _Phone();
    final coordinator = FakeRegisterCoordinator();
    final vm = RegisterViewModel(
      server: DefaultRegisterServer(authRepository: phone.auth, legalRepository: phone.legal),
      coordinator: coordinator,
      stageDuration: Duration.zero,
    )
      ..onName('Joana Prado')
      ..onUsername('joana.prado')
      ..onEmail('joana@coffee.dev')
      ..onPassword('cafe1234')
      ..onAccepted(true);
    await vm.submit();
    await pumpEventQueue();
    final user = coordinator.registeredUser!;
    expect(user.termsAccepted, isTrue);
    expect(user.emailConfirmed, isTrue, reason: 'confirmação simulada');
    expect(PostLoginRouter.stepsFor(user), [LoginStep.address, LoginStep.home]);
    expect(await phone.login('joana.prado', 'cafe1234'), 1, reason: 'a conta nova entra pelo usuário');
  });

  test('login → fechar o app → boas-vindas → Home com 1 toque', () async {
    final phone = _Phone();
    expect(await phone.login('ana', '123456'), 1);
    phone.open();
    final account = await phone.auth.remembered();
    expect(account?.name, 'Ana Souza');
    expect(account?.sessionActive, isTrue);
    expect(await phone.welcome(account!), ['in']);
    expect(phone.auth.hasSession, isTrue);
  });

  test('sair → o aparelho é esquecido → login completo', () async {
    final phone = _Phone();
    await phone.login('ana@coffee.dev', '123456');
    await phone.auth.logout();
    phone.open();
    expect(await phone.auth.remembered(), isNull);
  });

  test('sessão vencida → tela de senha → Home', () async {
    final phone = _Phone();
    await phone.login('ana', '123456');
    phone.open();
    _Phone.clock = _Phone.clock.add(const Duration(hours: 25));
    final account = (await phone.auth.remembered())!;
    expect(account.sessionActive, isFalse);
    expect(await phone.welcome(account), ['password']);

    final coordinator = _PasswordCoordinator();
    final vm = PasswordViewModel(account: account, server: DefaultPasswordServer(authRepository: phone.auth), coordinator: coordinator)
      ..onPassword('123456');
    await vm.submit();
    expect(coordinator.didSignIn, isTrue);
    expect(phone.auth.hasSession, isTrue);
  });

  test('recuperação pela caixa de demonstração → entra com a senha nova; a antiga deixa de valer', () async {
    final phone = _Phone();
    final coordinator = FakeRecoveryCoordinator();
    final vm = PasswordRecoveryViewModel(
        server: DefaultPasswordRecoveryServer(authRepository: phone.auth), coordinator: coordinator, identifier: 'ana');
    await vm.requestCode();
    expect(vm.inboxAvailable, isTrue);
    await vm.openDemoInbox();
    final code = RegExp(r'\b\d{6}\b').firstMatch(coordinator.shown!.body)!.group(0)!;
    vm
      ..onCode(code)
      ..onNewPassword('nova2026');
    await vm.reset();
    expect(coordinator.doneMessage, isNotNull);
    vm.dispose();

    expect(await phone.login('ana', '123456'), 0, reason: 'a senha antiga não vale mais');
    expect(await phone.login('ana', 'nova2026'), 1);
  });
}

class _PasswordCoordinator extends Fake implements PasswordCoordinator {
  bool didSignIn = false;

  @override
  void signedIn(User user) => didSignIn = true;
}
