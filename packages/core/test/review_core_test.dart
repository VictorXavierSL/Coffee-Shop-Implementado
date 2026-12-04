import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// 019 T005: contador e limpeza do comentário, modelos e repositório no simulador.
void main() {
  test('ReviewText: emoji composto conta 1; corte não parte o emoji; limpeza igual à do servidor', () {
    const family = '👨‍👩‍👧';
    expect(ReviewText.count(family * 3), 3);
    expect(ReviewText.clip(family * 251), family * 250);
    expect(ReviewText.clip('abc', 2), 'ab');
    expect(ReviewText.clean('  bom\u{200B}\u{202E} café \n\n\n\n\nok  '), 'bom café \n\n\nok');
    expect(ReviewText.clean('   '), isNull);
  });

  test('modelos 1.4.0 e leitura tolerante sem os campos novos', () {
    final p = Product.fromJson({
      'id': 'p',
      'name': 'Mocha',
      'subtitle': 's',
      'description': 'd',
      'categoryId': 'c',
      'rating': 4.5,
      'reviewCount': 2,
      'sizes': const [],
      'canReview': true,
      'myReview': {'rating': 4, 'comment': null, 'status': 'hidden', 'updatedAt': '2026-12-03T10:00:00Z'},
    });
    expect((p.canReview, p.myReview!.rating, p.myReview!.hidden), (true, 4, true));
    final old = Review.fromJson({'id': 'r', 'authorName': 'Ana S.', 'rating': 5, 'comment': null, 'createdAt': '2026-12-03T10:00:00Z'});
    expect(old.verifiedPurchase, isFalse);
    final state = OrderRatingState.fromJson({'orderRated': true, 'rating': null, 'pendingProductIds': ['p']});
    expect((state.hasPending, OrderRatingState.fromJson({'orderRated': true, 'pendingProductIds': const []}).hasPending),
        (true, false));
  });

  test('repositório no simulador: só quem recebeu avalia', () async {
    final db = MockDatabase();
    final store = InMemorySessionStore();
    final api = AuthorizedApiClient(inner: MockApiClient(database: db, latency: Duration.zero, demoMode: true), sessionStore: store);
    await AuthRepository(api: api, sessionStore: store).login(identifier: 'ana@coffee.dev', password: '123456');
    final reviews = ReviewRepository(api: api);
    await expectLater(reviews.saveProductReview('p_flat_white', rating: 5),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'review_not_allowed')));
    await CartRepository(api: api).add('p_flat_white');
    final orders = OrderRepository(api: api);
    final order = await orders.checkout(
      deliveryType: DeliveryType.pickUp,
      paymentMethod: PaymentMethod.pix,
      idempotencyKey: OrderRepository.newIdempotencyKey(),
    );
    // 024: as operações de demonstração são do ADM.
    final admin = await AdminRepository.signInDemo(MockApiClient(database: db, latency: Duration.zero, demoMode: true));
    await admin.settlePix(order.id);
    await expectLater(reviews.saveOrderRating(order.id, rating: 5),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'order_not_received')));
    for (var i = 0; i < 4; i++) {
      await admin.advance(order.id);
    }
    final received = await orders.order(order.id);
    expect(received.status, OrderStatus.pickedUp);
    expect(received.rating!.pendingProductIds, ['p_flat_white']);
    expect((await reviews.saveProductReview('p_flat_white', rating: 4, comment: '  Ótimo  ')).comment, 'Ótimo');
    expect((await reviews.saveOrderRating(order.id, rating: 5)).rating, 5);
    final after = await orders.order(order.id);
    expect((after.rating!.orderRated, after.rating!.hasPending), (true, false));
  });
}
