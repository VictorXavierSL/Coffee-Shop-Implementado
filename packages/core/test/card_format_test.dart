import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 011-A T004: os mesmos casos de `server/test/unit/card_brand_test.dart`.
void main() {
  final now = DateTime.utc(2026, 12, 3, 12);
  const ok = CardDraft(number: '4242 4242 4242 4242', holderName: 'Ana Souza', expiry: '12/30', cvv: '123');

  test('bandeiras: Elo antes de Visa; Mastercard nas duas faixas; o resto é Cartão', () {
    for (final (number, brand) in [
      ('4242424242424242', CardBrand.visa),
      ('5555555555554444', CardBrand.mastercard),
      ('2221000000000009', CardBrand.mastercard),
      ('6362970000457013', CardBrand.elo),
      ('4389350000000000', CardBrand.elo),
      ('5067000000000000', CardBrand.elo),
      ('378282246310005', CardBrand.other),
    ]) {
      expect(CardFormat.brandOf(number), brand, reason: number);
    }
  });

  test('limpeza, Luhn, agrupamento de 4 em 4 e máscara MM/AA', () {
    expect(CardFormat.clean('4242-4242 4242 4242'), '4242424242424242');
    expect(CardFormat.clean('4242a'), isNull);
    expect(CardFormat.luhn('4242424242424242'), isTrue);
    expect(CardFormat.luhn('4242424242424241'), isFalse);
    expect(CardFormat.group('42424242424'), '4242 4242 424');
    expect(CardFormat.expiryMask('1230'), '12/30');
    expect(CardFormat.expiryMask('1'), '1');
  });

  test('mensagem por campo: Luhn, nome, validade, CVV', () {
    expect(CardFormat.validate(ok, now), isEmpty);
    expect(CardFormat.validate(ok.copyWith(number: '4242 4242 4242 4241'), now).keys, ['number']);
    expect(CardFormat.validate(ok.copyWith(holderName: 'A', cvv: '12', expiry: '13/30'), now).keys,
        ['holderName', 'expiry', 'cvv']);
    expect(CardFormat.validate(ok.copyWith(expiry: '12/26'), now), isEmpty);
    expect(CardFormat.validate(ok.copyWith(expiry: '11/26'), now)['expiry'], 'Cartão vencido.');
    expect(CardFormat.validate(ok.copyWith(expiry: '11/26'), DateTime.utc(2026, 12, 1, 1)), isEmpty);
  });
}
