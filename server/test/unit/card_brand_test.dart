import 'package:coffee_server/server.dart';
import 'package:test/test.dart';

/// 011-A T003: limpeza, Luhn, bandeira e validade. Os mesmos casos estão em
/// `packages/core/test/card_format_test.dart`.
void main() {
  final now = DateTime.utc(2026, 12, 3, 12);
  Map<String, dynamic> body({String number = '4242 4242 4242 4242', String holder = 'Ana Souza', String expiry = '12/30', String cvv = '123'}) =>
      {'number': number, 'holderName': holder, 'expiry': expiry, 'cvv': cvv};
  List<(String, String)> problems(Map<String, dynamic> b) =>
      [for (final p in CardBrand.check(b, now).problems) (p['field']!, p['rule']!)];

  test('bandeiras: Elo antes de Visa; Mastercard nas duas faixas; o resto é other', () {
    for (final (number, brand) in [
      ('4242424242424242', 'visa'),
      ('5555555555554444', 'mastercard'),
      ('2221000000000009', 'mastercard'),
      ('6362970000457013', 'elo'),
      ('4389350000000000', 'elo'),
      ('5067000000000000', 'elo'),
      ('378282246310005', 'other'),
    ]) {
      expect(CardBrand.brandOf(number), brand, reason: number);
    }
  });

  test('limpeza e Luhn', () {
    expect(CardBrand.clean('4242-4242 4242 4242'), '4242424242424242');
    expect(CardBrand.clean('4242a'), isNull);
    expect(CardBrand.luhn('4242424242424242'), isTrue);
    expect(CardBrand.luhn('4242424242424241'), isFalse);
  });

  test('campos: formato, Luhn, CVV e nome; todos os errados de uma vez', () {
    expect(problems(body()), isEmpty);
    expect(problems(body(number: '4242 4242 4242 4241')), [('number', 'luhn')]);
    expect(problems(body(number: '4242')), [('number', 'format')]);
    expect(problems(body(holder: 'A', cvv: '12', expiry: '13/30')),
        [('holderName', 'format'), ('expiry', 'format'), ('cvv', 'format')]);
    expect(problems(body(holder: '<script>')), [('holderName', 'format')]);
  });

  test('validade: mês atual vale, anterior vence, mais de 20 anos não', () {
    expect(problems(body(expiry: '12/26')), isEmpty);
    expect(problems(body(expiry: '11/26')), [('expiry', 'expired')]);
    expect(problems(body(expiry: '01/47')), [('expiry', 'too_far')]);
    // 1º de dezembro às 01:00 UTC ainda é novembro em Palmas.
    expect(CardBrand.check(body(expiry: '11/26'), DateTime.utc(2026, 12, 1, 1)).problems, isEmpty);
  });

  test('cartão pronto: só o mascarado e o nome em maiúsculas', () {
    final card = CardBrand.check(body(holder: '  ana   souza '), now).card!;
    expect((card.brand, card.last4, card.holder, card.month, card.year), ('visa', '4242', 'ANA SOUZA', 12, 2030));
  });
}
