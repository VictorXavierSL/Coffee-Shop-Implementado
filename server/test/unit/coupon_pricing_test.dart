import 'package:coffee_server/server.dart';
import 'package:coffee_server/src/orders/pricing.dart';
import 'package:test/test.dart';

PricedLine _line(String product, int unitCents, int qty) =>
    PricedLine(productId: product, name: product, size: 'M', quantity: qty, unitCents: unitCents);

/// 022-A T005: desconto puro do cupom (research R3) e normalização do código (R4).
void main() {
  group('CouponCode.normalize', () {
    test('apara, tira espaços e põe em maiúsculas', () {
      expect(CouponCode.normalize(' cafe10 '), 'CAFE10');
      expect(CouponCode.normalize('ca fe 10'), 'CAFE10');
    });
    test('fora do formato → null', () {
      for (final bad in ['abc', "' OR '1'='1", '%', 'CAFE_10', '<script>', 'A' * 21, 'A' * 41, null, 10]) {
        expect(CouponCode.normalize(bad), isNull, reason: '$bad');
      }
    });
  });

  group('CouponPricing.discount', () {
    int discount(String kind, int value, List<PricedLine> lines, {Set<String> only = const {}, int fee = 0}) {
      final subtotal = lines.fold<int>(0, (s, l) => s + l.totalCents);
      return CouponPricing.discount(
        kind: kind,
        valueCents: value,
        baseCents: CouponPricing.base(lines, only),
        subtotalCents: subtotal,
        feeCents: fee,
      );
    }

    test('percentual: 10% de R\$ 29,80 = 2,98', () {
      expect(discount('percent', 1000, [_line('p_caffe_mocha', 1490, 2)]), 298);
    });
    test('arredonda meio para cima no centavo: 10% de 4,95 = 0,50', () {
      expect(discount('percent', 1000, [_line('a', 495, 1)], fee: 500), 50);
    });
    test('só sobre os participantes', () {
      final lines = [_line('p_caffe_mocha', 1490, 1), _line('p_americano', 990, 1)];
      expect(discount('percent', 5000, lines, only: {'p_caffe_mocha'}), 745);
    });
    test('fixo nunca passa da base nem alcança a taxa', () {
      expect(discount('fixed', 500, [_line('a', 1490, 1)], fee: 500), 500);
      expect(discount('fixed', 500, [_line('a', 300, 1)], fee: 500), 300);
    });
    test('piso de R\$ 1,00: produtos de 4,90 com retirada e R\$ 5,00 fixo → total 1,00', () {
      final d = discount('fixed', 500, [_line('a', 490, 1)]);
      expect(490 - d, 100);
    });
  });

  test('PriceSummary com cupom: total = subtotal + taxa − cupom; taxa intacta', () {
    final s = PriceSummary(subtotalCents: 2980, feeOriginalCents: 700, feeCents: 500).withCoupon('CAFE10', 298);
    final json = s.toJson();
    expect(json['total'], 31.82);
    expect(json['deliveryFee'], 5.0);
    expect(json['coupon'], {'code': 'CAFE10', 'amount': 2.98, 'label': 'Desconto (CAFE10)'});
  });
}
