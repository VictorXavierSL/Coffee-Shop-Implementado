import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 022-A T006/T008/T016: modelos dos cupons e os repositórios contra o simulador.
void main() {
  test('Promotion 1.3.0 e Cart com cupom leem o contrato; 1.0.0 continua lendo', () {
    final old = Promotion.fromJson({'id': 'promo_bogo', 'tag': 'Promo', 'title': 'Leve 2, pague 1', 'imageUrl': null});
    expect((old.couponCode, old.isSaved, old.hasProducts), (null, false, false));
    final p = Promotion.fromJson({
      'id': 'promo_bogo',
      'tag': 'Promo',
      'title': 'Leve 2, pague 1',
      'imageUrl': null,
      'rule': '50%',
      'startsAt': '2026-11-01T00:00:00Z',
      'endsAt': '2027-11-01T00:00:00Z',
      'couponCode': 'LEVE2',
      'hasProducts': true,
      'isSaved': false,
    });
    expect((p.couponCode, p.hasProducts, p.copyWith(isSaved: true).isSaved), ('LEVE2', true, true));
    final s = PriceSummary.fromJson({
      'subtotal': 29.8,
      'deliveryFeeOriginal': 7,
      'deliveryFee': 5,
      'discount': 2,
      'discountLabel': '1 desconto aplicado',
      'total': 31.82,
      'coupon': {'code': 'CAFE10', 'amount': 2.98, 'label': 'Desconto (CAFE10)'},
    });
    expect((s.coupon!.code, s.coupon!.amount, s.coupon!.label), ('CAFE10', 2.98, 'Desconto (CAFE10)'));
  });

  group('repositórios no simulador', () {
    late ApiClient api;
    late MockDatabase db;
    setUp(() async {
      db = MockDatabase();
      final store = InMemorySessionStore();
      api = AuthorizedApiClient(inner: MockApiClient(database: db, latency: Duration.zero), sessionStore: store);
      await AuthRepository(api: api, sessionStore: store).login(identifier: 'ana@coffee.dev', password: '123456');
    });

    test('promoções: banner primeiro, cafés do LEVE2, salvar → isSaved', () async {
      final catalog = CatalogRepository(api: api);
      final promos = await catalog.promotions();
      expect(promos.map((p) => p.couponCode), ['LEVE2', 'CAFE10']);
      expect((await catalog.promotionProducts('promo_bogo')).map((p) => p.id), ['p_caffe_mocha', 'p_flat_white']);
      final coupons = CouponRepository(api: api);
      expect((await coupons.save('LEVE2')).origin, CouponOrigin.promotion);
      expect((await catalog.promotions()).first.isSaved, isTrue);
      expect((await coupons.wallet()).map((c) => c.code), contains('LEVE2'));
    });

    test('aplicar, recusar com o código do contrato e remover', () async {
      final cart = CartRepository(api: api);
      final coupons = CouponRepository(api: api);
      await cart.add('p_caffe_mocha', quantity: 2);
      final applied = await coupons.apply(' cafe10 ', deliveryType: DeliveryType.pickUp);
      expect((applied.coupon!.code, applied.coupon!.amount, applied.summary.total), ('CAFE10', 2.98, 26.82));
      await expectLater(coupons.apply('VENCIDO'),
          throwsA(isA<ApiException>().having((e) => e.code, 'code', 'coupon_expired')));
      expect((await coupons.remove()).coupon, isNull);
    });
  });
}
