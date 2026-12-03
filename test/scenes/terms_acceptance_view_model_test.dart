import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/scenes/terms_acceptance/terms_acceptance_view_model.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'onda2_scenes_test.dart' show FakeTermsCoordinator, FakeTermsServer;

/// 021-A T015 e T027: os dois modos da tela de aceite, os links e a saída.
void main() {
  tearDown(InterScreenEnvironment.reset);

  test('primeiro acesso: saída "Sair"; versão nova: "Agora não" (US3)', () async {
    final first = TermsAcceptanceViewModel(server: FakeTermsServer(), coordinator: FakeTermsCoordinator());
    await first.load();
    expect(first.logoutLabel, 'Sair');

    final update = TermsAcceptanceViewModel(
        server: FakeTermsServer()..summary = 'Novo prazo de guarda.', coordinator: FakeTermsCoordinator());
    await update.load();
    expect(update.logoutLabel, 'Agora não');
  });

  test('"Agora não" encerra a sessão e vai ao login, sem aceitar', () async {
    final server = FakeTermsServer()..summary = 'Novo prazo de guarda.';
    final coordinator = FakeTermsCoordinator();
    final vm = TermsAcceptanceViewModel(server: server, coordinator: coordinator);
    await vm.load();
    await vm.logout();
    expect(server.loggedOut, isTrue);
    expect(coordinator.didLogOut, isTrue);
    expect(server.accepted, isNull);
    expect(coordinator.acceptedUser, isNull);
  });

  test('os nomes abrem os documentos', () {
    final coordinator = FakeTermsCoordinator();
    final vm = TermsAcceptanceViewModel(server: FakeTermsServer(), coordinator: coordinator);
    vm.openTerms();
    vm.openPrivacy();
    expect(coordinator.opened, [LegalType.terms, LegalType.privacy]);
  });

  test('o botão só habilita depois de marcar a caixa', () async {
    final vm = TermsAcceptanceViewModel(server: FakeTermsServer(), coordinator: FakeTermsCoordinator());
    await vm.load();
    expect(vm.acceptButton.isEnabled, isFalse);
    vm.toggle(true);
    expect(vm.acceptButton.isEnabled, isTrue);
  });

  test('saiu outra versão enquanto lia (409 terms_outdated): desmarca e pede de novo', () async {
    final server = FakeTermsServer()
      ..acceptError = const ApiException(statusCode: 409, code: 'terms_outdated', message: 'x', details: {
        'terms': {'version': '1.1', 'effectiveAt': '2026-12-03T00:00:00Z'},
        'privacy': {'version': '1.0', 'effectiveAt': '2026-12-02T00:00:00Z'},
      });
    final coordinator = FakeTermsCoordinator();
    final vm = TermsAcceptanceViewModel(server: server, coordinator: coordinator);
    await vm.load();
    vm.toggle(true);
    await vm.accept();
    expect(vm.checked, isFalse);
    expect(vm.message, isNotNull);
    expect(coordinator.acceptedUser, isNull);
  });
}
