import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 023: modelos da personalização e a regra 9 do contrato no simulador (adicional que acabou).
void main() {
  test('CustomizationOptions lê o detalhe; prévia = leite + adicionais × quantidade', () {
    final o = CustomizationOptions.fromJson({
      'sugar': {
        'options': [
          {'id': 'sugar_normal', 'label': 'Normal', 'price': 0},
        ],
        'defaultId': 'sugar_normal',
      },
      'milk': {
        'options': [
          {'id': 'milk_whole', 'label': 'Integral', 'price': 0},
          {'id': 'milk_oat', 'label': 'Aveia', 'price': 2.0},
        ],
        'defaultId': 'milk_whole',
      },
      'extras': [
        {'id': 'extra_shot', 'name': 'Dose extra', 'price': 3.0, 'maxQuantity': 2, 'isAvailable': true},
      ],
      'noteMaxLength': 100,
      'novoCampo': true,
    });
    expect(o.defaults.milk, 'milk_whole');
    expect(o.extrasPrice(const Customization(milk: 'milk_oat', extras: {'extra_shot': 2})), 8.0);
    final noMilk = CustomizationOptions.fromJson({
      'sugar': {'options': [{'id': 'sugar_normal', 'label': 'Normal', 'price': 0}], 'defaultId': 'sugar_normal'},
      'milk': null,
      'extras': <Object>[],
      'noteMaxLength': 100,
    });
    expect(noMilk.milk, isNull);
  });

  test('Customization.toJson tira quantidade 0 e observação vazia', () {
    const c = Customization(sugar: 'sugar_less', extras: {'extra_shot': 0, 'extra_whipped': 1}, note: '  ');
    expect(c.toJson(), {
      'sugar': 'sugar_less',
      'extras': [
        {'id': 'extra_whipped', 'quantity': 1},
      ],
    });
  });

  test('CartLine sem personalização (1.2.0) continua lendo; com resumo, guarda o resumo', () {
    final line = CartLine.fromJson({
      'lineId': 'cl_1',
      'productId': 'p_caffe_mocha',
      'name': 'Caffe Mocha',
      'size': 'M',
      'quantity': 1,
      'unitPrice': 14.9,
      'lineTotal': 14.9,
      'customizationSummary': 'Aveia',
      'customization': {'sugar': 'sugar_normal', 'milk': 'milk_oat', 'extras': <Object>[], 'note': null},
    });
    expect(line.customization.milk, 'milk_oat');
    expect(line.customizationSummary, 'Aveia');
  });

  test('regra 9 no simulador: adicional que acabou sai, preço cai e vem o aviso', () async {
    final db = MockDatabase();
    final store = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: MockApiClient(database: db, latency: Duration.zero), sessionStore: store);
    await AuthRepository(api: api, sessionStore: store).login(identifier: 'ana@coffee.dev', password: '123456');
    final cart = CartRepository(api: api);
    await cart.add('p_caffe_mocha', customization: const Customization(extras: {'extra_whipped': 1}));
    final both = await cart.add('p_caffe_mocha');
    expect(both.lines, hasLength(2));
    db.cart.customization.unavailable.add('extra_whipped');
    final after = await cart.get();
    expect(after.lines, hasLength(1));
    expect(after.lines.single.quantity, 2);
    expect(after.lines.single.unitPrice, 14.9);
    expect(after.notices.single.code, 'customization_removed');
    expect((await cart.get()).notices, isEmpty);
  });
}
