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
  editModeTests();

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
  group('passo do mapa (014-B)', () {
    Future<AddressFormViewModel> filled(FakeAddressServer server) async {
      final vm = make(server, FakeAddressCoordinator());
      vm.onCepChanged('77006002');
      await pumpEventQueue();
      vm
        ..onBlock('Quadra 104 Norte')
        ..onLot('10');
      return vm;
    }

    AddressLocation located({bool found = true, String? tiles = 'https://t/{z}/{x}/{y}.png'}) => AddressLocation(
        point: const MapPoint(-10.1789, -48.3276), found: found, source: MapSource.osm, tileUrl: tiles, attribution: 'OSM');

    test('achado: abre o mapa, mostra a taxa e salva com o ponto confirmado', () async {
      final server = FakeAddressServer()..location = located();
      final vm = await filled(server);
      await vm.save();
      expect((vm.onMapStep, vm.mapDown, server.saved), (true, false, null));
      expect(vm.mapSummary!.detail, '1,2 km');
      expect(vm.confirmButton.label, 'Confirmar endereço');
      await vm.onPinMoved(const MapPoint(-10.1792, -48.3281));
      await vm.confirmPoint();
      expect(server.saved!.point, const MapPoint(-10.1792, -48.3281));
    });

    test('não achado: o mapa abre no ponto aproximado e pede para arrastar', () async {
      final server = FakeAddressServer()..location = located(found: false);
      final vm = await filled(server);
      await vm.save();
      expect((vm.onMapStep, vm.location!.found), (true, false));
    });

    test('fora de Palmas e sem trajeto: aviso no mapa e "Confirmar" desligado', () async {
      final server = FakeAddressServer()..location = located();
      final vm = await filled(server);
      await vm.save();
      server.previewError = const ApiException(statusCode: 422, code: 'no_route', message: 'x');
      await vm.onPinMoved(const MapPoint(-10.2, -48.36));
      expect((vm.mapError, vm.canConfirm), (InterScreenTexts.noRoute, false));
      server.previewError = const ApiException(statusCode: 422, code: 'outside_service_area', message: 'x');
      await vm.onPinMoved(const MapPoint(-10.17, -48.88));
      expect(vm.mapError, contains('Palmas'));
      expect(vm.canConfirm, isFalse);
    });

    test('mapa fora: salva direto com o ponto pendente, sem inter tela', () async {
      final server = FakeAddressServer();
      final vm = await filled(server);
      await vm.save();
      expect((vm.onMapStep, server.saved!.point, vm.interScreen), (false, null, null));
    });

    test('sem imagens (plano B): mapa simplificado e "Salvar endereço" pendente', () async {
      final server = FakeAddressServer()..location = located(found: false, tiles: null);
      final vm = await filled(server);
      await vm.save();
      expect((vm.mapDown, vm.confirmButton.label), (true, 'Salvar endereço'));
      await vm.confirmPoint();
      expect(server.saved!.point, isNull);
    });
  });
}

/// 014-C T035: pelo perfil, a tela abre preenchida; desistir não salva nada.
void editModeTests() {
  test('modo edição: campos com o endereço atual; voltar fecha sem salvar', () async {
    final server = FakeAddressServer()
      ..current = const DeliveryAddress(
        cep: '77001002',
        street: 'Praça Girassóis',
        district: 'Plano Diretor Norte',
        block: 'Quadra 104 Norte',
        lot: '10',
        formatted: 'Quadra 104 Norte, Praça Girassóis, Lote 10, Plano Diretor Norte, Palmas-TO',
      );
    final coordinator = FakeAddressCoordinator();
    final vm = AddressFormViewModel(server: server, coordinator: coordinator, firstAccess: false);
    expect(vm.cepField.initialValue, '77001-002');
    expect((vm.streetField.initialValue, vm.lotField.initialValue), ('Praça Girassóis', '10'));
    expect(vm.cepOk, isTrue);
    vm.close();
    expect(coordinator.closed, isTrue);
    expect(server.saved, isNull);
  });
}
