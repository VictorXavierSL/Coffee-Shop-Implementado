import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_texts.dart';
import 'package:coffee_shop/scenes/register/register_view_model.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'onda2_scenes_test.dart' show FakeRegisterCoordinator, FakeRegisterServer;

/// 005 US2 (T041) e 021-A US1 (T014). Os casos básicos do cadastro estão em
/// `onda2_scenes_test.dart`; aqui ficam os do aceite dos termos e da foto que falha.
void main() {
  tearDown(InterScreenEnvironment.reset);

  RegisterViewModel make(FakeRegisterServer server, FakeRegisterCoordinator coordinator) =>
      RegisterViewModel(server: server, coordinator: coordinator, stageDuration: Duration.zero);

  void fill(RegisterViewModel vm) => vm
    ..onName('Joana Prado')
    ..onUsername('joana.prado')
    ..onEmail('joana@coffee.dev')
    ..onPassword('cafe1234');

  test('os nomes dos termos abrem os documentos e os dados continuam preenchidos', () {
    final coordinator = FakeRegisterCoordinator();
    final vm = make(FakeRegisterServer(), coordinator);
    fill(vm);
    vm.onAccepted(true);
    vm.openTerms();
    vm.openPrivacy();
    expect(coordinator.events, ['doc:terms', 'doc:privacy']);
    expect(vm.accepted, isTrue);
    expect(vm.submitButton.isEnabled, isTrue, reason: 'nada se perdeu ao abrir os termos');
  });

  test('409 terms_outdated: desmarca o aceite e pede para aceitar a versão nova', () async {
    final server = FakeRegisterServer()
      ..error = const ApiException(statusCode: 409, code: 'terms_outdated', message: 'x');
    final coordinator = FakeRegisterCoordinator();
    final vm = make(server, coordinator);
    fill(vm);
    vm.onAccepted(true);
    await vm.submit();
    expect(vm.accepted, isFalse);
    expect(vm.formError, InterScreenTexts.termsOutdated);
    expect(vm.submitButton.isEnabled, isFalse);
    expect(coordinator.registeredUser, isNull);
  });

  test('usuário em uso aparece no campo do usuário', () async {
    final server = FakeRegisterServer()
      ..error = const ApiException(statusCode: 409, code: 'username_taken', message: 'x');
    final vm = make(server, FakeRegisterCoordinator());
    fill(vm);
    vm.onAccepted(true);
    await vm.submit();
    expect(vm.usernameField.errorText, InterScreenTexts.usernameTaken);
  });

  test('a regra de senha lista o que falta enquanto digita', () {
    final vm = make(FakeRegisterServer(), FakeRegisterCoordinator());
    vm.onPassword('abc');
    expect(vm.passwordRules.rules.where((r) => !r.met), isNotEmpty);
    vm.onPassword('cafe1234');
    expect(vm.passwordRules.rules.where((r) => !r.met), isEmpty);
  });
}
