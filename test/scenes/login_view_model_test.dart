import 'package:coffee_shop/scenes/login/login_coordinator.dart';
import 'package:coffee_shop/scenes/login/login_server.dart';
import 'package:coffee_shop/scenes/login/login_view_model.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

class FakeLoginServer implements LoginServer {
  ApiException? error;
  int calls = 0;
  String? lastIdentifier;
  AuthProvider? lastProvider;

  @override
  Future<User> login({required String identifier, required String password}) async {
    calls++;
    lastIdentifier = identifier;
    if (error != null) throw error!;
    return testUser;
  }

  @override
  Future<User> external(AuthProvider provider) async {
    calls++;
    lastProvider = provider;
    if (error != null) throw error!;
    return testUser;
  }
}

class FakeLoginCoordinator implements LoginCoordinator {
  /// Quantas vezes entrou (segue para a fila pós-login).
  int homeCalls = 0;
  bool authorizes = true;
  String? recoveryResult;
  final errors = <String>[];
  final infos = <String>[];
  final events = <String>[];

  @override
  void signedIn(User user) => homeCalls++;

  @override
  void openRegister() => events.add('register');

  @override
  Future<String?> openRecovery(String identifier) async {
    events.add('recovery:$identifier');
    return recoveryResult;
  }

  @override
  void openDocument(LegalType type) => events.add('doc:${type.name}');

  @override
  Future<bool> authorize(AuthProvider provider) async => authorizes;

  @override
  void showError(String message) => errors.add(message);

  @override
  void showInfo(String message) => infos.add(message);
}

void main() {
  late FakeLoginServer server;
  late FakeLoginCoordinator coordinator;
  late LoginViewModel vm;

  setUp(() {
    server = FakeLoginServer();
    coordinator = FakeLoginCoordinator();
    vm = LoginViewModel(server: server, coordinator: coordinator);
  });

  test('e-mail inválido não chama o servidor', () async {
    vm.onIdentifierChanged('ana@');
    vm.onPasswordChanged('123456');
    await vm.submit();

    expect(server.calls, 0);
    expect(vm.identifierError, isNotNull);
    expect(coordinator.homeCalls, 0);
  });

  test('aceita nome de usuário no lugar do e-mail (005 US1)', () async {
    vm.onIdentifierChanged('ana');
    vm.onPasswordChanged('123456');
    await vm.submit();

    expect(server.lastIdentifier, 'ana');
    expect(coordinator.homeCalls, 1);
  });

  test('senha curta mostra erro no campo', () async {
    vm.onIdentifierChanged('ana@coffee.dev');
    vm.onPasswordChanged('123');
    await vm.submit();

    expect(vm.passwordError, contains('6'));
    expect(vm.passwordField.errorText, vm.passwordError);
  });

  test('login válido segue para a fila pós-login', () async {
    vm.onIdentifierChanged('ana@coffee.dev');
    vm.onPasswordChanged('123456');
    await vm.submit();

    expect(server.calls, 1);
    expect(coordinator.homeCalls, 1);
    expect(vm.isLoading, isFalse);
  });

  test('credenciais erradas: mensagem do catálogo no formulário e continua no login', () async {
    server.error = invalidCredentials;
    vm.onIdentifierChanged('ana@coffee.dev');
    vm.onPasswordChanged('errada1');
    await vm.submit();

    expect(coordinator.homeCalls, 0);
    expect(vm.formError, 'Usuário ou senha incorretos.');
    expect(vm.interScreen, isNull, reason: 'erro de formulário não é tela inteira');
  });

  test('botão desabilitado enquanto os campos estão vazios', () {
    expect(vm.submitButton.isEnabled, isFalse);
    vm.onIdentifierChanged('a@b.co');
    vm.onPasswordChanged('123456');
    expect(vm.submitButton.isEnabled, isTrue);
  });

  test('Google: só chama o servidor depois de autorizar (005 US3)', () async {
    coordinator.authorizes = false;
    await vm.continueWith(AuthProvider.google);
    expect(server.calls, 0);

    coordinator.authorizes = true;
    await vm.continueWith(AuthProvider.google);
    expect(server.lastProvider, AuthProvider.google);
    expect(coordinator.homeCalls, 1);
  });

  test('esqueci a senha leva o identificador e mostra o aviso na volta', () async {
    coordinator.recoveryResult = 'Senha alterada.';
    vm.onIdentifierChanged('ana');
    await vm.forgotPassword();
    expect(coordinator.events, ['recovery:ana']);
    expect(coordinator.infos, ['Senha alterada.']);
  });

  test('rodapé abre Termos, Privacidade e Créditos (021-A)', () {
    vm.openTerms();
    vm.openPrivacy();
    vm.openCredits();
    expect(coordinator.events, ['doc:terms', 'doc:privacy', 'doc:credits']);
  });
}
