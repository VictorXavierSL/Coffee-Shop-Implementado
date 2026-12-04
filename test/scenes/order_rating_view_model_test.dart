import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:coffee_shop/scenes/order_rating/order_rating_coordinator.dart';
import 'package:coffee_shop/scenes/order_rating/order_rating_server.dart';
import 'package:coffee_shop/scenes/order_rating/order_rating_view_model.dart';

Json _line(String id, String name) =>
    {'productId': id, 'name': name, 'size': 'M', 'quantity': 1, 'unitPrice': 14.9, 'sizeMl': 250};

Json _order({Json? rating, String deliveryType = 'deliver'}) => {
      'id': 'ord_1',
      'status': 'delivered',
      'deliveryType': deliveryType,
      'address': null,
      'paymentMethod': 'pix',
      'items': [_line('p_mocha', 'Caffe Mocha'), _line('p_flat', 'Flat White'), _line('p_mocha', 'Caffe Mocha')],
      'summary': {'subtotal': 44.7, 'deliveryFeeOriginal': 0, 'deliveryFee': 0, 'discount': 0, 'total': 44.7},
      'createdAt': '2026-12-03T10:00:00Z',
      'estimatedMinutes': 10,
      'courier': null,
      'rating': rating ?? {'orderRated': false, 'rating': null, 'pendingProductIds': ['p_flat', 'p_mocha']},
    };

Json _product(String id, {Json? mine}) => {
      'id': id,
      'name': id,
      'subtitle': '',
      'description': '',
      'categoryId': 'c',
      'rating': 4.5,
      'reviewCount': 1,
      'sizes': const [],
      'canReview': true,
      'myReview': mine,
    };

class _Server implements OrderRatingServer {
  Json current = _order();
  final mine = <String, Json>{};
  ApiException? failNext;
  final sent = <(String, int, String?)>[];

  @override
  Future<Order> order(String id) async => Order.fromJson(current);

  @override
  Future<Product> product(String id) async => Product.fromJson(_product(id, mine: mine[id]));

  Future<MyReview> _save(String key, int rating, String? comment) async {
    final e = failNext;
    if (e != null) {
      failNext = null;
      throw e;
    }
    sent.add((key, rating, comment));
    return MyReview.fromJson({'rating': rating, 'comment': comment, 'status': 'visible', 'updatedAt': '2026-12-03T12:00:00Z'});
  }

  @override
  Future<MyReview> saveOrderRating(String orderId, int rating, String? comment) => _save('order', rating, comment);

  @override
  Future<MyReview> saveProductReview(String productId, int rating, String? comment) => _save(productId, rating, comment);
}

class _Coordinator implements OrderRatingCoordinator {
  final messages = <String>[];
  @override
  void close() {}
  @override
  void showMessage(AppMessageViewModel message) => messages.add(message.text);
  @override
  void sessionExpired() {}
}

void main() {
  test('lista: "Como foi o pedido?" e cada café uma vez; retirada fala em retirada', () async {
    final s = _Server()..current = _order(deliveryType: 'pick_up');
    final v = OrderRatingViewModel(orderId: 'ord_1', server: s, coordinator: _Coordinator());
    await v.load();
    expect(v.entries.map((e) => e.name), ['Como foi o pedido?', 'Caffe Mocha', 'Flat White']);
    expect(v.entries.first.detail, 'Atendimento e retirada');
    expect(v.entries[1].detail, 'Tamanho M · 250 ml');
    v.dispose();
  });

  test('sem nota não envia; limite de 250; enviar agradece e marca como avaliado', () async {
    final s = _Server();
    final c = _Coordinator();
    final v = OrderRatingViewModel(orderId: 'ord_1', server: s, coordinator: c);
    await v.load();
    final mocha = v.entries[1];
    v.open(mocha);
    expect((v.form!.canSubmit, v.form!.counterLabel, v.form!.subtitle), (false, '0/250', 'Café 1 de 2 · Tamanho M · 250 ml'));
    await v.submit();
    expect(v.formError, OrderRatingViewModel.ratingRequired);
    v.setRating(4);
    v.setComment('a' * 300);
    expect(v.form!.counterLabel, '250/250');
    v.setComment('  Cremoso  ');
    await v.submit();
    expect(s.sent.single, ('p_mocha', 4, 'Cremoso'));
    expect((v.editing, mocha.done, c.messages.single), (null, true, OrderRatingViewModel.thanks));
    expect((v.actionLabel(mocha), v.statusLabel(mocha)), ('Editar avaliação', 'Avaliado: 4 estrelas'));
    v.dispose();
  });

  test('falha mantém a nota e o texto; tentar de novo envia o mesmo', () async {
    final s = _Server()..failNext = ApiException.timeout;
    final v = OrderRatingViewModel(orderId: 'ord_1', server: s, coordinator: _Coordinator());
    await v.load();
    v.open(v.entries.first);
    v.setRating(2);
    v.setComment('Demorou');
    await v.submit();
    expect((v.editing?.isOrder, v.draftRating, v.draftComment, v.formError != null), (true, 2, 'Demorou', true));
    await v.submit();
    expect(s.sent.single, ('order', 2, 'Demorou'));
    v.dispose();
  });

  test('US3: editar abre com a nota e o comentário já enviados (também de outro pedido)', () async {
    final s = _Server()
      ..mine['p_flat'] = {'rating': 5, 'comment': 'Perfeito', 'status': 'visible', 'updatedAt': '2026-12-01T10:00:00Z'}
      ..current = _order(rating: {
        'orderRated': true,
        'rating': {'rating': 3, 'comment': null, 'status': 'visible', 'updatedAt': '2026-12-03T10:00:00Z'},
        'pendingProductIds': ['p_mocha'],
      });
    final v = OrderRatingViewModel(orderId: 'ord_1', server: s, coordinator: _Coordinator());
    await v.load();
    final flat = v.entries.firstWhere((e) => e.productId == 'p_flat');
    v.open(flat);
    expect((v.draftRating, v.draftComment), (5, 'Perfeito'));
    v.setRating(3);
    await v.submit();
    expect(s.sent.single, ('p_flat', 3, 'Perfeito'));
    expect(v.entries.first.review!.rating, 3);
    v.dispose();
  });

  test('não permitido e pedido não recebido viram mensagem curta', () async {
    final s = _Server();
    final v = OrderRatingViewModel(orderId: 'ord_1', server: s, coordinator: _Coordinator());
    await v.load();
    v.open(v.entries[1]);
    v.setRating(5);
    s.failNext = const ApiException(statusCode: 403, code: 'review_not_allowed', message: 'x');
    await v.submit();
    expect(v.formError, OrderRatingViewModel.notAllowed);
    v.dispose();
    final notYet = _Server()..current = {..._order(), 'status': 'on_the_way', 'rating': null};
    final w = OrderRatingViewModel(orderId: 'ord_1', server: notYet, coordinator: _Coordinator());
    await w.load();
    expect(w.loadError, OrderRatingViewModel.notReceived);
    w.dispose();
  });
}
