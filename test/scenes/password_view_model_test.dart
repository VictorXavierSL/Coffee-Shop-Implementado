import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_texts.dart';
import 'package:coffee_shop/scenes/password/password_coordinator.dart';
import 'package:coffee_shop/scenes/password/password_server.dart';
import 'package:coffee_shop/scenes/password/password_view_model.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// 005 US5, T030: tela de senha da conta lembrada (mesmas regras do login).
class _Server implements PasswordServer {
  ApiException? error;
  String? identifier;
  AuthProvider? externalWith;

  @override
  Future<User> login({required String identifier, required String password}) async {
    this.identifier = identifier;
    if (error != null) throw error!;
    return testUser;
  }

  @override
  Future<User> external(AuthProvider provider) async {
    externalWith = provider;
    return testUser;
  }
}

class _Coordinator implements PasswordCoordinator {
  _Coordinator({this.authorizes = true, this.recoveryMessage});
  final bool authorizes;
  final String? recoveryMessage;
  final events = <String>[];

  @override
  void signedIn(User user) => events.add('in');

  @override
  Future<String?> openRecovery(String identifier) async {
    events.add('recovery:$identifier');
    return recoveryMessage;
  }

  @override
  Future<bool> authorize(AuthProvider provider) async {
    events.add('sheet:${provider.apiValue}');
    return authorizes;
  }

  @override
  void useAnotherAccount() => events.add('login');

  @override
  void showInfo(String message) => events.add('info:$message');
}

RememberedAccount _account([AuthProvider provider = AuthProvider.password]) => RememberedAccount(
    name: 'Ana Souza', initials: 'AS', loginHint: 'ana', provider: provider, sessionActive: false);

void main() {
  tearDown(InterScreenEnvironment.reset);

  test('entra com o identificador lembrado e segue', () async {
    final server = _Server();
    final coordinator = _Coordinator();
    final vm = PasswordViewModel(account: _account(), server: server, coordinator: coordinator);
    expect(vm.greeting, 'Olá de novo, Ana');
    vm.onPassword('123456');
    await vm.submit();
    expect(server.identifier, 'ana');
    expect(coordinator.events, ['in']);
  });

  test('senha errada: a mesma mensagem única do login', () async {
    final server = _Server()..error = invalidCredentials;
    final vm = PasswordViewModel(account: _account(), server: server, coordinator: _Coordinator());
    vm.onPassword('errada1');
    await vm.submit();
    expect(vm.error, InterScreenTexts.invalidCredentials);
  });

  test('bloqueio por tentativas mostra os minutos', () async {
    final server = _Server()
      ..error = const ApiException(
          statusCode: 429, code: 'account_locked', message: 'x', details: {'retryAfterSeconds': 600});
    final vm = PasswordViewModel(account: _account(), server: server, coordinator: _Coordinator());
    vm.onPassword('errada1');
    await vm.submit();
    expect(vm.error, InterScreenTexts.accountLocked(600));
  });

  test('senha vazia não chama o servidor', () async {
    final server = _Server();
    final vm = PasswordViewModel(account: _account(), server: server, coordinator: _Coordinator());
    await vm.submit();
    expect(vm.error, isNotNull);
    expect(server.identifier, isNull);
  });

  test('"Esqueci minha senha" leva o identificador e mostra o aviso na volta', () async {
    final coordinator = _Coordinator(recoveryMessage: InterScreenTexts.passwordChanged);
    await PasswordViewModel(account: _account(), server: _Server(), coordinator: coordinator).forgotPassword();
    expect(coordinator.events, ['recovery:ana', 'info:${InterScreenTexts.passwordChanged}']);
  });

  test('conta Google usa o botão do provedor no lugar da senha', () async {
    final server = _Server();
    final coordinator = _Coordinator();
    final vm = PasswordViewModel(account: _account(AuthProvider.google), server: server, coordinator: coordinator);
    expect(vm.usesProvider, isTrue);
    await vm.continueWithProvider();
    expect(coordinator.events, ['sheet:google', 'in']);
    expect(server.externalWith, AuthProvider.google);
  });

  test('cancelar a folha do provedor não entra', () async {
    final server = _Server();
    final coordinator = _Coordinator(authorizes: false);
    await PasswordViewModel(account: _account(AuthProvider.apple), server: server, coordinator: coordinator)
        .continueWithProvider();
    expect(coordinator.events, ['sheet:apple']);
    expect(server.externalWith, isNull);
  });

  test('"Usar outra conta" vai ao login completo', () {
    final coordinator = _Coordinator();
    PasswordViewModel(account: _account(), server: _Server(), coordinator: coordinator).useAnotherAccount();
    expect(coordinator.events, ['login']);
  });
}
