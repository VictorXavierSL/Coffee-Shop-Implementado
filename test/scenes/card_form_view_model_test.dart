import 'package:coffee_shop/scenes/card_form/card_form_coordinator.dart';
import 'package:coffee_shop/scenes/card_form/card_form_server.dart';
import 'package:coffee_shop/scenes/card_form/card_form_view_model.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

class _Server implements CardFormServer {
  ApiException? error;
  final sent = <CardDraft>[];

  @override
  Future<SavedCard> create(CardDraft draft) async {
    sent.add(draft);
    if (error != null) throw error!;
    return SavedCard.fromJson({
      'id': 'card_9',
      'brand': 'visa',
      'last4': '4242',
      'holderName': 'ANA SOUZA',
      'expiryMonth': 12,
      'expiryYear': 2030,
    });
  }
}

class _Coordinator implements CardFormCoordinator {
  final events = <String>[];
  bool discard = true;
  SavedCard? saved_;

  @override
  void saved(SavedCard card) {
    saved_ = card;
    events.add('saved:${card.id}');
  }

  @override
  void close() => events.add('close');

  @override
  Future<bool> confirmDiscard() async {
    events.add('confirm');
    return discard;
  }

  @override
  void showMessage(AppMessageViewModel message) => events.add('message:${message.text}');

  @override
  void sessionExpired() => events.add('session_expired');
}

/// 011-A T007/T010: erros no campo certo, recusas do servidor, imagem do cartão e saída.
void main() {
  late _Server server;
  late _Coordinator coordinator;
  late CardFormViewModel vm;

  setUp(() {
    server = _Server();
    coordinator = _Coordinator();
    vm = CardFormViewModel(server: server, coordinator: coordinator, now: () => DateTime.utc(2026, 12, 3, 12));
  });

  void fill({String number = '4242424242424242', String holder = 'Ana Souza', String expiry = '1230', String cvv = '123'}) {
    vm
      ..changeNumber(number)
      ..changeHolder(holder)
      ..changeExpiry(expiry)
      ..changeCvv(cvv);
  }

  test('imagem toma forma: bandeira pelo número, "•" no resto, validade com barra', () {
    expect(vm.preview.brandLabel, 'Cartão');
    vm.changeNumber('636297');
    expect((vm.preview.brand, vm.preview.brandLabel), ('elo', 'Elo'));
    expect(vm.preview.numberLabel, '6362 97•• •••• ••••');
    vm.changeExpiry('123');
    expect(vm.preview.expiryLabel, '12/3');
  });

  test('ajuda local: Luhn, validade vencida e CVV no campo certo, sem chamar o servidor', () async {
    fill(number: '4242424242424241', expiry: '1126', cvv: '12');
    await vm.save();
    expect(vm.errors.keys, ['number', 'expiry', 'cvv']);
    expect(vm.numberField.errorText, 'Número de cartão inválido. Confira os dígitos.');
    expect(server.sent, isEmpty);
    vm.changeCvv('123');
    expect(vm.errors.containsKey('cvv'), isFalse);
  });

  test('sucesso devolve o cartão mascarado e esquece o rascunho', () async {
    fill();
    await vm.save();
    expect(coordinator.events, ['saved:card_9']);
    expect(coordinator.saved_!.last4, '4242');
    expect(vm.draft.isEmpty, isTrue);
  });

  test('recusas do servidor: repetido no número, limite como mensagem, campo do 400', () async {
    fill();
    server.error = const ApiException(statusCode: 409, code: 'card_duplicate', message: 'Este cartão já está cadastrado.');
    await vm.save();
    expect(vm.errors['number'], 'Este cartão já está cadastrado.');
    server.error = const ApiException(
        statusCode: 422, code: 'card_limit', message: 'Você já tem 5 cartões. Remova um para adicionar outro.');
    await vm.save();
    expect(coordinator.events.last, 'message:Você já tem 5 cartões. Remova um para adicionar outro.');
    server.error = const ApiException(statusCode: 400, code: 'validation_error', message: 'Dados inválidos.', details: {
      'fields': [
        {'field': 'expiry', 'rule': 'expired'},
      ],
    });
    await vm.save();
    expect(vm.errors, {'expiry': 'Cartão vencido.'});
  });

  test('sair: vazio fecha direto; preenchido pergunta e "Continuar editando" fica', () async {
    await vm.leave();
    expect(coordinator.events, ['close']);
    coordinator.events.clear();
    vm.changeNumber('4242');
    coordinator.discard = false;
    await vm.leave();
    expect(coordinator.events, ['confirm']);
    coordinator.discard = true;
    await vm.leave();
    expect(coordinator.events, ['confirm', 'confirm', 'close']);
  });
}
