import 'dart:async';

import 'package:core/core.dart';

abstract interface class OrderServer {
  /// Endereço de entrega da conta (014-A); `null` = ainda não cadastrado.
  Address? get defaultAddress;

  /// 014-B: o endereço salvo ainda não tem o ponto confirmado no mapa.
  bool get addressPointPending;

  /// `GET /me/cards` — cartões salvos, mascarados (007 D-B).
  Future<List<SavedCard>> cards();

  /// `POST /orders` 1.3.0 (o carrinho da conta). Com cartão: 20 s e, se estourar, repete uma vez
  /// com a **mesma** chave (research R12). Pagamento ainda `pending` → consulta até sair.
  Future<Order> checkout({
    required DeliveryType deliveryType,
    required PaymentMethod paymentMethod,
    required String idempotencyKey,
    required double expectedTotal,
    Address? address,
    String? savedCardId,
    String? cvv,
  });

  /// `GET /me/coupons` — "Seus cupons" na folha (022-A R2).
  Future<List<AccountCoupon>> wallet();

  /// `PUT /me/cart/coupon` — aplica ou troca o cupom.
  Future<Cart> applyCoupon(String code, {required DeliveryType deliveryType});

  /// `DELETE /me/cart/coupon`.
  Future<Cart> removeCoupon({required DeliveryType deliveryType});

  /// Chave nova para uma tentativa de compra.
  String newIdempotencyKey();
}

class DefaultOrderServer implements OrderServer {
  DefaultOrderServer({
    required OrderRepository orderRepository,
    required AuthRepository authRepository,
    required CardRepository cardRepository,
    required CouponRepository couponRepository,
    this.pollInterval = const Duration(seconds: 1),
    this.maxPolls = 20,
  })  : _orders = orderRepository,
        _auth = authRepository,
        _cards = cardRepository,
        _coupons = couponRepository;

  final OrderRepository _orders;
  final AuthRepository _auth;
  final CardRepository _cards;
  final CouponRepository _coupons;
  final Duration pollInterval;
  final int maxPolls;

  @override
  Address? get defaultAddress => _auth.currentUser?.address;

  @override
  bool get addressPointPending {
    final a = _auth.currentUser?.deliveryAddress;
    return a != null && !a.pointConfirmed;
  }

  @override
  Future<List<SavedCard>> cards() => _cards.list();

  @override
  Future<Order> checkout({
    required DeliveryType deliveryType,
    required PaymentMethod paymentMethod,
    required String idempotencyKey,
    required double expectedTotal,
    Address? address,
    String? savedCardId,
    String? cvv,
  }) async {
    Future<Order> send() => _orders.checkout(
          deliveryType: deliveryType,
          paymentMethod: paymentMethod,
          idempotencyKey: idempotencyKey,
          address: address,
          savedCardId: savedCardId,
          cvv: cvv,
          expectedTotal: expectedTotal,
        );
    Order order;
    try {
      order = await send();
    } on ApiException catch (e) {
      if (e.code != 'timeout' || paymentMethod == PaymentMethod.pix) rethrow;
      order = await send(); // a mesma chave devolve o pedido no estado atual (R2)
    }
    // O Pix (015) não espera o banco aqui: a tela do Pix acompanha.
    final waitsBank = paymentMethod != PaymentMethod.pix;
    for (var i = 0; waitsBank && i < maxPolls && order.payment?.status == PaymentStatus.pending; i++) {
      await Future<void>.delayed(pollInterval);
      order = await _orders.order(order.id);
    }
    return order;
  }

  @override
  String newIdempotencyKey() => OrderRepository.newIdempotencyKey();

  @override
  Future<List<AccountCoupon>> wallet() => _coupons.wallet();

  @override
  Future<Cart> applyCoupon(String code, {required DeliveryType deliveryType}) =>
      _coupons.apply(code, deliveryType: deliveryType);

  @override
  Future<Cart> removeCoupon({required DeliveryType deliveryType}) => _coupons.remove(deliveryType: deliveryType);
}
