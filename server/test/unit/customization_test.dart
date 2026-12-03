import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

/// 023 T005: forma canônica, validação, observação, preço e resumo (funções puras).
void main() {
  OptionRow opt(String id, String label, String summary, {int cents = 0, bool isDefault = false, bool on = true}) =>
      OptionRow(id: id, label: label, summary: summary, cents: cents, isDefault: isDefault, isAvailable: on);
  ExtraRow extra(String id, String name, String one, String many, int cents, int max, {bool on = true}) =>
      ExtraRow(id: id, name: name, one: one, many: many, cents: cents, max: max, isAvailable: on);

  final sugar = [
    opt('sugar_less', 'Pouco', 'Pouco açúcar'),
    opt('sugar_normal', 'Normal', 'Açúcar normal', isDefault: true),
  ];
  final milk = [
    opt('milk_whole', 'Integral', 'Leite integral', isDefault: true),
    opt('milk_oat', 'Aveia', 'Aveia', cents: 200),
  ];
  ProductOptions mocha({bool whippedOn = true}) => ProductOptions(sugar: sugar, milk: milk, extras: [
        extra('extra_shot', 'Dose extra de espresso', '+1 dose', '+{n} doses', 300, 2),
        extra('extra_whipped', 'Chantilly', '+1 chantilly', '+{n} chantilly', 250, 1, on: whippedOn),
      ]);
  final americano = ProductOptions(sugar: sugar, milk: null, extras: [
    extra('extra_shot', 'Dose extra de espresso', '+1 dose', '+{n} doses', 300, 2),
  ]);

  List<String> rules(Map? raw, ProductOptions o) => [for (final p in Customization.validate(raw, o).problems) p['rule']!];

  test('ausente = tudo padrão; extras com 0 saem e ficam em ordem de id', () {
    final none = Customization.validate(null, mocha()).value!;
    expect(none.toJson(), {'sugar': 'sugar_normal', 'milk': 'milk_whole', 'extras': <Object>[], 'note': null});
    final c = Customization.validate({
      'extras': [
        {'id': 'extra_whipped', 'quantity': 1},
        {'id': 'extra_shot', 'quantity': 0},
      ],
    }, mocha())
        .value!;
    expect(c.extras, [(id: 'extra_whipped', quantity: 1)]);
    expect(Customization.validate(null, americano).value!.milk, isNull);
  });

  test('mesma escolha escrita de jeitos diferentes → mesmo hash; observação diferente → outro', () {
    final a = Customization.validate({'sugar': 'sugar_normal', 'milk': 'milk_whole'}, mocha()).value!;
    final b = Customization.validate({'extras': <Object>[]}, mocha()).value!;
    final c = Customization.validate({'note': 'morno'}, mocha()).value!;
    expect(a.hash, b.hash);
    expect(a.hash, isNot(c.hash));
  });

  test('recusas: not_offered, not_allowed, max_quantity, unavailable, too_long', () {
    expect(rules({'sugar': "x' OR '1'='1"}, mocha()), ['not_offered']);
    expect(rules({'milk': 'milk_oat'}, americano), ['not_allowed']);
    expect(rules({'extras': [{'id': 'extra_whipped', 'quantity': 1}]}, americano), ['not_offered']);
    expect(rules({'extras': [{'id': 'extra_shot', 'quantity': 3}]}, mocha()), ['max_quantity']);
    expect(rules({'extras': [{'id': 'extra_whipped', 'quantity': 1}]}, mocha(whippedOn: false)), ['unavailable']);
    expect(rules({'note': 'a' * 101}, mocha()), ['too_long']);
    expect(rules({'note': 'a' * 100}, mocha()), isEmpty);
  });

  test('formato do corpo (400): tipos, quantidade fora de 0..5, repetido e mais de 10 itens', () {
    List<String> shape(Object? raw) => [for (final p in Customization.shape(raw)) p['rule']!];
    expect(shape(null), isEmpty);
    expect(shape('x'), ['type']);
    expect(shape({'sugar': 1}), ['type']);
    expect(shape({'extras': [{'id': 'a', 'quantity': 6}]}), ['range']);
    expect(shape({'extras': [{'id': 'a', 'quantity': 1}, {'id': 'a', 'quantity': 1}]}), ['duplicate']);
    expect(shape({'extras': List.generate(11, (i) => {'id': 'e$i', 'quantity': 1})}), ['max_items']);
    expect(shape({'size': 'M'}), ['unknown']);
  });

  test('observação: controles fora, quebras viram espaço, só espaços → null', () {
    expect(Customization.cleanNote('  bem\nquente\t\u0000 '), 'bem quente');
    expect(Customization.cleanNote('   '), isNull);
    expect(Customization.cleanNote(null), isNull);
  });

  test('preço: leite + adicionais × quantidade; resumo na ordem leite · açúcar · extras · obs.', () {
    final c = Customization.validate({
      'milk': 'milk_oat',
      'sugar': 'sugar_less',
      'extras': [
        {'id': 'extra_shot', 'quantity': 2},
      ],
      'note': 'bem quente',
    }, mocha())
        .value!;
    expect(Customization.extraCents(c, mocha()), 800);
    expect(Customization.summary(c, mocha()), 'Aveia · Pouco açúcar · +2 doses · Obs.: bem quente');
    expect(Customization.summary(Customization.validate(null, mocha()).value!, mocha()), isNull);
  });

  test('adicional que acabou sai da linha com a mensagem; leite que acabou volta ao padrão', () {
    final c = Customization.validate({
      'milk': 'milk_oat',
      'extras': [
        {'id': 'extra_whipped', 'quantity': 1},
      ],
    }, mocha())
        .value!;
    final noOat = ProductOptions(
      sugar: sugar,
      milk: [milk.first, opt('milk_oat', 'Aveia', 'Aveia', cents: 200, on: false)],
      extras: mocha(whippedOn: false).extras,
    );
    final r = Customization.dropUnavailable(c, noOat, 'Latte');
    expect(r.value.milk, 'milk_whole');
    expect(r.value.extras, isEmpty);
    expect(r.removed, [
      'O leite Aveia acabou e seu Latte voltou para Integral.',
      'O adicional Chantilly acabou e saiu do seu Latte.',
    ]);
  });
}
