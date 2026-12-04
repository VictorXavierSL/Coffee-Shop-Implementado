import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/scenes/welcome/welcome_view_model.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'onda2_scenes_test.dart' show FakeWelcomeCoordinator, FakeWelcomeServer;

/// 005 US5/US3, T030 e T050: boas-vindas de conta com senha e de conta Google/Apple.
RememberedAccount _account(AuthProvider provider, {required bool active}) => RememberedAccount(
      name: provider == AuthProvider.google ? 'Bia Google' : 'Ana Souza',
      initials: provider == AuthProvider.google ? 'BG' : 'AS',
      loginHint: provider == AuthProvider.google ? 'bia.google@coffee.dev' : 'ana',
      provider: provider,
      sessionActive: active,
    );

void main() {
  tearDown(InterScreenEnvironment.reset);

  test('saudação com o primeiro nome', () {
    final vm = WelcomeViewModel(
        account: _account(AuthProvider.password, active: true),
        server: FakeWelcomeServer(),
        coordinator: FakeWelcomeCoordinator());
    expect(vm.greeting, 'Que bom te ver, Ana!');
  });

  test('rodapé de estudo abre Termos, Privacidade e Créditos sem login (021-A T013)', () {
    final coordinator = FakeWelcomeCoordinator();
    final vm = WelcomeViewModel(
        account: _account(AuthProvider.password, active: true), server: FakeWelcomeServer(), coordinator: coordinator);
    vm.footer
      ..onTerms()
      ..onPrivacy()
      ..onCredits();
    expect(coordinator.events, ['doc:terms', 'doc:privacy', 'doc:credits']);
    expect(vm.footer.note, contains('Projeto de estudo'));
  });

  test('lembrete esquecido no servidor (404) → login completo', () async {
    final server = FakeWelcomeServer()
      ..error = const ApiException(statusCode: 404, code: 'remembered_not_found', message: 'x');
    final coordinator = FakeWelcomeCoordinator();
    await WelcomeViewModel(account: _account(AuthProvider.password, active: true), server: server, coordinator: coordinator)
        .enter();
    expect(coordinator.events, ['login']);
  });

  group('conta Google/Apple com a sessão vencida (FR-017)', () {
    test('sessão inativa: "Entrar" repete a folha e entra, sem tela de senha', () async {
      final server = FakeWelcomeServer();
      final coordinator = FakeWelcomeCoordinator();
      await WelcomeViewModel(account: _account(AuthProvider.google, active: false), server: server, coordinator: coordinator)
          .enter();
      expect(coordinator.events, ['sheet:google', 'in']);
      expect(server.externalWith, AuthProvider.google);
    });

    test('venceu no servidor (401 session_expired): também repete a folha', () async {
      final server = FakeWelcomeServer()
        ..error = const ApiException(statusCode: 401, code: 'session_expired', message: 'x');
      final coordinator = FakeWelcomeCoordinator();
      await WelcomeViewModel(account: _account(AuthProvider.google, active: true), server: server, coordinator: coordinator)
          .enter();
      expect(coordinator.events, ['sheet:google', 'in']);
      expect(coordinator.events, isNot(contains(startsWith('password'))));
    });

    test('cancelar a folha deixa a pessoa na boas-vindas', () async {
      final server = FakeWelcomeServer();
      final coordinator = FakeWelcomeCoordinator(authorizes: false);
      await WelcomeViewModel(account: _account(AuthProvider.google, active: false), server: server, coordinator: coordinator)
          .enter();
      expect(coordinator.events, ['sheet:google']);
      expect(server.externalWith, isNull);
    });
  });

  test('conta com senha e sessão inativa continua indo à tela de senha', () async {
    final coordinator = FakeWelcomeCoordinator();
    await WelcomeViewModel(
            account: _account(AuthProvider.password, active: false), server: FakeWelcomeServer(), coordinator: coordinator)
        .enter();
    expect(coordinator.events, ['password']);
  });
}
