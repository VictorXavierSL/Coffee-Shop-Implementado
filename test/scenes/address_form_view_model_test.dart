import 'package:coffee_shop/app/inter_screens/inter_screen_controller.dart';
import 'package:coffee_shop/app/inter_screens/inter_screen_texts.dart';
import 'package:coffee_shop/scenes/address_form/address_form_view_model.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'onda2_scenes_test.dart' show FakeAddressCoordinator, FakeAddressServer;

/// 014-A T010: mensagens da FR-011 no campo certo, plano B, primeiro acesso sem "voltar" e com
/// "Sair da conta". (O caminho feliz e o plano B básico estão em `onda2_scenes_test.dart`.)
void main() {
  tearDown(InterScreenEnvironment.reset);

  AddressFormViewModel make(FakeAddressServer server, FakeAddressCoordinator coordinator, {bool firstAccess = true}) =>
      AddressFormViewModel(server: server, coordinator: coordinator, firstAccess: firstAccess);

  group('mensagens no campo do CEP (FR-011)', () {
    for (final (code, text) in [
      ('invalid_cep', InterScreenTexts.invalidCep),
      ('cep_not_found', InterScreenTexts.cepNotFound),
      ('outside_service_area', InterScreenTexts.outsideServiceArea),
    ]) {
      test('$code na consulta → "$text" no CEP e não salva', () async {
        final server = FakeAddressServer()..lookupError = ApiException(statusCode: 422, code: code, message: 'x');
        final vm = make(server, FakeAddressCoordinator());
        vm.onCepChanged('77001002');
        await pumpEventQueue();
        expect(vm.cepField.errorText, text);
        expect(vm.cepOk, isFalse);
        await vm.save();
        expect(server.saved, isNull);
      });
    }

    test('CEP com menos de 8 dígitos não consulta o servidor', () async {
      final server = FakeAddressServer()..lookupError = const ApiException(statusCode: 422, code: 'invalid_cep', message: 'x');
      final vm = make(server, FakeAddressCoordinator());
      vm.onCepChanged('7700');
      await pumpEventQueue();
      expect(vm.cepField.errorText, isNull);
      expect(vm.cepOk, isFalse);
    });

    test('servidor recusa no salvar (CEP saiu da área) → erro volta ao CEP', () async {
      final server = FakeAddressServer()
        ..saveError = const ApiException(statusCode: 422, code: 'outside_service_area', message: 'x');
      final vm = make(server, FakeAddressCoordinator());
      vm.onCepChanged('77001002');
      await pumpEventQueue();
      vm
        ..onBlock('Quadra 104 Norte')
        ..onLot('10');
      await vm.save();
      expect(vm.cepField.errorText, InterScreenTexts.outsideServiceArea);
      expect(vm.cepOk, isFalse);
    });

    test('validation_error do servidor marca o campo indicado em details.fields', () async {
      final server = FakeAddressServer()
        ..saveError = const ApiException(statusCode: 400, code: 'validation_error', message: 'x', details: {
          'fields': [
            {'field': 'lot', 'rule': 'format'}
          ]
        });
      final vm = make(server, FakeAddressCoordinator());
      vm.onCepChanged('77001002');
      await pumpEventQueue();
      vm
        ..onBlock('Quadra 104 Norte')
        ..onLot('10');
      await vm.save();
      expect(vm.lotField.errorText, isNotNull);
      expect(vm.blockField.errorText, isNull);
    });
  });

  group('regras locais (mesmas do servidor, 014-A R5)', () {
    test('texto com < ou > na referência não é enviado', () async {
      final server = FakeAddressServer();
      final vm = make(server, FakeAddressCoordinator());
      vm.onCepChanged('77001002');
      await pumpEventQueue();
      vm
        ..onBlock('<script>')
        ..onLot('10');
      await vm.save();
      expect(server.saved, isNull);
      expect(vm.blockField.errorText, isNotNull);
    });
  });

  group('primeiro acesso (014 US1)', () {
    test('sem "voltar": a tela marca o primeiro acesso', () {
      expect(make(FakeAddressServer(), FakeAddressCoordinator()).firstAccess, isTrue);
      expect(make(FakeAddressServer(), FakeAddressCoordinator(), firstAccess: false).firstAccess, isFalse);
    });

    test('"Sair da conta" faz o logout da 005 e vai ao login, sem salvar', () async {
      final server = FakeAddressServer();
      final coordinator = FakeAddressCoordinator();
      await make(server, coordinator).logout();
      expect(server.loggedOut, isTrue);
      expect(coordinator.didLogOut, isTrue);
      expect(server.saved, isNull);
      expect(coordinator.savedUser, isNull);
    });
  });
}
